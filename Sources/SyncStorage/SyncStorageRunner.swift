import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import os.log

#if os(macOS) || os(Linux) || os(Windows)

final class SyncStorageRunner {
    /// Floor pin: resolve-latest raises patch on the same major.minor + channel.
    private static let syncStorageReleaseVersionFloor = "v0.4.3-tms-6.0"
    private static let keepAliveIntervalSec: TimeInterval = 25
    private static let keepAliveTimeoutSec: TimeInterval = 5
    private static let waitCompletionTimeoutSec: TimeInterval = 120

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "TestItAdapter",
        category: "SyncStorageRunner"
    )

    private let preferredPort: Int
    private var port: Int
    private let baseURL: String
    private let privateToken: String
    private let projectId: String
    private let configuredPath: String?

    private var testRunId: String
    private var resolvedReleaseVersion: String?

    private let workerPID: String
    private var isMaster: Bool = false
    private var isAlreadyInProgress: Bool = false
    private var isRunning: Bool = false
    private var isExternal: Bool = false

    private var process: Process?
    private var outputPipe: Pipe?
    private let verboseLogs: Bool
    private var keepAliveTimer: DispatchSourceTimer?

    private let apiResponseQueue = DispatchQueue.global(qos: .utility)

    private let startupTimeoutSeconds: TimeInterval = 30
    private let startupCheckIntervalSeconds: TimeInterval = 1
    private let postStartupDelaySeconds: TimeInterval = 2

    init(
        testRunId: String,
        port: Int,
        baseURL: String,
        privateToken: String,
        projectId: String,
        syncStoragePath: String?
    ) throws {
        guard !testRunId.isEmpty, testRunId.lowercased() != "null" else {
            throw SyncStorageError.invalidConfiguration("testRunId is empty")
        }
        let preferred = port > 0 && port <= 65535 ? port : SyncStoragePortPolicy.defaultPort

        self.testRunId = testRunId
        self.preferredPort = preferred
        self.port = preferred
        self.baseURL = baseURL
        self.privateToken = privateToken
        self.projectId = projectId
        self.configuredPath = syncStoragePath
        self.workerPID =
            "worker-\(ProcessInfo.processInfo.processIdentifier)-\(Int64(Date().timeIntervalSince1970 * 1000))"
        self.verboseLogs = Self.isVerboseLoggingEnabled()
        rebindClients()
    }

    // MARK: - Public API

    /// Start or attach. Foreign testRunId / bind-register race → port+1 .. +maxBump.
    /// Do not kill SS from process-exit hooks; wait via `completeProcessing()`.
    @discardableResult
    func start() -> Bool {
        if isRunning { return true }

        let maxBump = SyncStoragePortPolicy.resolvePortMaxBump()
        for offset in 0 ... maxBump {
            let candidate = preferredPort + offset
            port = candidate
            rebindClients()

            let healthOk = healthCheckOk()
            let runningId = healthOk ? fetchHealthTestRunId() : nil
            let action = SyncStoragePortPolicy.resolvePortAction(
                healthOk: healthOk,
                runningTestRunId: runningId,
                myTestRunId: testRunId
            )

            if action == .tryNext {
                Self.logger.info(
                    "Port \(candidate) busy with testRunId=\(runningId ?? "?", privacy: .public); trying \(candidate + 1)"
                )
                continue
            }

            if candidate != preferredPort {
                Self.logger.info(
                    "syncStoragePort effective=\(self.port) (preferred=\(self.preferredPort))"
                )
            }

            if action == SyncStoragePortAction.attach {
                if runningId == nil {
                    Self.logger.warning(
                        "Existing sync-storage on port \(self.port) does not report testRunId in /health; compatibility cannot be verified. Current testRunId: \(self.testRunId, privacy: .public)"
                    )
                }
                isExternal = true
                if tryRegister() {
                    isRunning = true
                    return true
                }
                isExternal = false
                Self.logger.info(
                    "Attach/register failed on port \(candidate) (race or incompatible); trying next"
                )
                continue
            }

            if tryStartOwnedProcess() {
                isExternal = false
                if tryRegister() {
                    isRunning = true
                    return true
                }
                cleanupFailedSpawn()
                Self.logger.info(
                    "Could not claim port \(candidate) for testRunId=\(self.testRunId, privacy: .public); trying next"
                )
                continue
            }

            cleanupFailedSpawn()
            Self.logger.info("Could not start sync-storage on port \(candidate); trying next")
        }

        Self.logger.warning(
            "No free sync-storage port in \(self.preferredPort)..\(self.preferredPort + maxBump) for testRunId \(self.testRunId, privacy: .public)"
        )
        return false
    }

    /// Stop keep-alive and terminate owned child only (no wait-completion). Prefer `completeProcessing()`.
    func stop() {
        stopKeepAlive()
        isRunning = false
        isAlreadyInProgress = false
        isMaster = false
        destroyOwnedProcess()
    }

    func setWorkerStatus(_ status: String) {
        guard isRunning else { return }

        let req = SetWorkerStatusRequest(pid: workerPID, status: status, testRunId: testRunId)
        let ok = waitBool { done in
            _ = WorkersAPI.setWorkerStatusPost(
                setWorkerStatusRequest: req,
                apiResponseQueue: apiResponseQueue
            ) { _, error in
                done(error == nil)
            }
        }
        if !ok {
            Self.logger.error("SyncStorage setWorkerStatus failed")
        }
        // Mid-run completed: stop keep-alive only — never wait-completion here (multi-suite).
        if status == "completed" {
            stopKeepAlive()
        }
    }

    /// Master waits for Work X; then destroys owned child. Call once from suite teardown.
    func completeProcessing() {
        stopKeepAlive()
        guard isRunning, isMaster else {
            isRunning = false
            return
        }

        _ = waitCompletion()
        isRunning = false
        isAlreadyInProgress = false
        destroyOwnedProcess()
    }

    func sendInProgressTestResult(autoTestExternalId: String, statusCode: String, startedOn: String) -> Bool {
        guard isRunning else { return false }
        guard isMaster else { return false }
        guard !isAlreadyInProgress else { return false }

        let model = TestResultCutApiModel(
            projectId: projectId,
            autoTestExternalId: autoTestExternalId,
            statusCode: statusCode,
            statusType: String(describing: Converter.mapStatusType(status: statusCode))
        )

        let ok = waitBool { done in
            _ = TestResultsAPI.inProgressTestResultPost(
                testRunId: testRunId,
                testResultCutApiModel: model,
                apiResponseQueue: apiResponseQueue
            ) { _, error in
                done(error == nil)
            }
        }

        if ok {
            isAlreadyInProgress = true
            return true
        }

        Self.logger.error("SyncStorage in_progress_test_result failed")
        return false
    }

    func updateTestRunId(_ testRunId: String) {
        self.testRunId = testRunId
    }

    func isMasterWorker() -> Bool { isMaster }

    // MARK: - Internals

    private func rebindClients() {
        SyncStorageClientAPI.basePath = "http://127.0.0.1:\(port)"
        SyncStorageClientAPI.apiResponseQueue = apiResponseQueue
    }

    private func buildArgs() -> [String] {
        var args: [String] = []
        if !testRunId.isEmpty { args.append(contentsOf: ["--testRunId", testRunId]) }
        args.append(contentsOf: ["--port", String(port)])
        if !baseURL.isEmpty { args.append(contentsOf: ["--baseURL", baseURL]) }
        if !privateToken.isEmpty { args.append(contentsOf: ["--privateToken", privateToken]) }
        return args
    }

    @discardableResult
    private func tryRegister() -> Bool {
        let req = RegisterRequest(
            pid: workerPID,
            testRunId: testRunId,
            baseUrl: baseURL,
            privateToken: privateToken
        )

        let resp: RegisterResponse? = waitResult { done in
            _ = WorkersAPI.registerPost(registerRequest: req, apiResponseQueue: apiResponseQueue) { data, error in
                if let error {
                    done(.failure(error))
                } else {
                    done(.success(data))
                }
            }
        }

        guard resp != nil else { return false }
        isMaster = resp?.isMaster ?? false
        if isMaster {
            Self.logger.info("SyncStorage master worker registered: \(self.workerPID, privacy: .public)")
        } else {
            Self.logger.info("SyncStorage worker registered: \(self.workerPID, privacy: .public)")
        }
        startKeepAlive()
        return true
    }

    private func tryStartOwnedProcess() -> Bool {
        do {
            let executablePath = try prepareExecutable()
            let args = buildArgs()
            Self.logger.info("Starting SyncStorage process: \(executablePath, privacy: .public)")

            let process = Process()
            process.executableURL = URL(fileURLWithPath: executablePath)
            process.arguments = args
            process.currentDirectoryURL = URL(
                fileURLWithPath: (executablePath as NSString).deletingLastPathComponent
            )

            if verboseLogs {
                let pipe = Pipe()
                process.standardOutput = pipe
                process.standardError = pipe
                self.outputPipe = pipe
            } else {
                process.standardOutput = FileHandle.nullDevice
                process.standardError = FileHandle.nullDevice
                self.outputPipe = nil
            }

            self.process = process
            try process.run()
            if verboseLogs, let pipe = outputPipe {
                readOutputAsync(from: pipe)
            }

            guard waitForStartup() else {
                Self.logger.error("SyncStorage failed to start within timeout")
                return false
            }

            let runningId = fetchHealthTestRunId()
            if let runningId, runningId != testRunId {
                Self.logger.info(
                    "Port \(self.port) became sync-storage for other testRunId=\(runningId, privacy: .public) after start race"
                )
                return false
            }

            Thread.sleep(forTimeInterval: postStartupDelaySeconds)
            return true
        } catch {
            Self.logger.error(
                "Failed to start SyncStorage: \(error.localizedDescription, privacy: .public)"
            )
            return false
        }
    }

    private func cleanupFailedSpawn() {
        stopKeepAlive()
        destroyOwnedProcess()
        isRunning = false
        isMaster = false
        isExternal = false
    }

    private func destroyOwnedProcess() {
        guard !isExternal else { return }
        guard let process else { return }
        outputPipe?.fileHandleForReading.readabilityHandler = nil
        if process.isRunning {
            process.terminate()
            _ = process.waitUntilExitTimeout(seconds: 5)
        }
        self.process = nil
        self.outputPipe = nil
    }

    private func waitForStartup() -> Bool {
        let deadline = Date().addingTimeInterval(startupTimeoutSeconds)
        while Date() < deadline {
            if healthCheckOk() { return true }
            Thread.sleep(forTimeInterval: startupCheckIntervalSeconds)
        }
        return false
    }

    private func healthCheckOk() -> Bool {
        waitBool { done in
            _ = HealthAPI.healthGet(apiResponseQueue: apiResponseQueue) { _, error in
                done(error == nil)
            }
        }
    }

    /// Raw /health JSON may include `testRunId` (0.4.x); generated model may omit it.
    private func fetchHealthTestRunId() -> String? {
        guard let url = URL(string: "http://127.0.0.1:\(port)/health") else { return nil }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 1)
        request.httpMethod = "GET"
        let semaphore = DispatchSemaphore(value: 0)
        var result: String?
        URLSession.shared.dataTask(with: request) { data, _, _ in
            defer { semaphore.signal() }
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let id = json["testRunId"] as? String,
                  !id.isEmpty
            else { return }
            result = id
        }.resume()
        semaphore.wait()
        return result
    }

    // MARK: - Keep-alive / completion (manual HTTP; OpenAPI client may lag)

    private func startKeepAlive() {
        stopKeepAlive()
        let timer = DispatchSource.makeTimerSource(queue: apiResponseQueue)
        timer.schedule(deadline: .now() + Self.keepAliveIntervalSec, repeating: Self.keepAliveIntervalSec)
        timer.setEventHandler { [weak self] in
            self?.sendKeepAlive()
        }
        keepAliveTimer = timer
        timer.resume()
    }

    private func stopKeepAlive() {
        keepAliveTimer?.cancel()
        keepAliveTimer = nil
    }

    private func sendKeepAlive() {
        guard let url = URL(string: "http://127.0.0.1:\(port)/keep_alive") else { return }
        var request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: Self.keepAliveTimeoutSec
        )
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: String] = ["pid": workerPID, "testRunId": testRunId]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        let semaphore = DispatchSemaphore(value: 0)
        URLSession.shared.dataTask(with: request) { data, response, error in
            defer { semaphore.signal() }
            if error != nil { return }
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if code == 404 {
                let text = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                if text.contains("Worker not found") {
                    Self.logger.warning("keep_alive: worker not found (pid=\(self.workerPID, privacy: .public))")
                }
            }
        }.resume()
        _ = semaphore.wait(timeout: .now() + Self.keepAliveTimeoutSec + 1)
    }

    @discardableResult
    private func waitCompletion() -> Bool {
        let path = "/wait-completion?testRunId=\(testRunId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? testRunId)"
        if getCompletion(path: path) { return true }
        let force = "/force-completion?testRunId=\(testRunId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? testRunId)"
        return getCompletion(path: force)
    }

    private func getCompletion(path: String) -> Bool {
        guard let url = URL(string: "http://127.0.0.1:\(port)\(path)") else { return false }
        var request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: Self.waitCompletionTimeoutSec
        )
        request.httpMethod = "GET"
        let semaphore = DispatchSemaphore(value: 0)
        var ok = false
        URLSession.shared.dataTask(with: request) { _, response, error in
            defer { semaphore.signal() }
            if error != nil { return }
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            ok = (200 ..< 300).contains(code)
        }.resume()
        _ = semaphore.wait(timeout: .now() + Self.waitCompletionTimeoutSec + 1)
        return ok
    }

    private func waitBool(_ start: (@escaping (Bool) -> Void) -> Void) -> Bool {
        let semaphore = DispatchSemaphore(value: 0)
        var result = false
        start { ok in
            result = ok
            semaphore.signal()
        }
        semaphore.wait()
        return result
    }

    private func waitResult<T>(_ start: (@escaping (Result<T?, Error>) -> Void) -> Void) -> T? {
        let semaphore = DispatchSemaphore(value: 0)
        var result: T?
        start { res in
            switch res {
            case .success(let value):
                result = value
            case .failure:
                result = nil
            }
            semaphore.signal()
        }
        semaphore.wait()
        return result
    }

    private func prepareExecutable() throws -> String {
        if let configuredPath, !configuredPath.isEmpty {
            if FileManager.default.fileExists(atPath: configuredPath) {
                return configuredPath
            }
            throw SyncStorageError.invalidConfiguration(
                "TMS_SYNC_STORAGE_PATH does not exist: \(configuredPath)"
            )
        }

        let version = resolvedReleaseVersion
            ?? SyncStorageReleaseResolver.resolveLatest(floorConstraint: Self.syncStorageReleaseVersionFloor)
        resolvedReleaseVersion = version

        let fileName = try executableFileName(version: version)
        let cacheDir = (FileManager.default.currentDirectoryPath as NSString)
            .appendingPathComponent("build/.caches")
        try FileManager.default.createDirectory(atPath: cacheDir, withIntermediateDirectories: true)
        let targetPath = (cacheDir as NSString).appendingPathComponent(fileName)

        if FileManager.default.fileExists(atPath: targetPath) {
            setExecutableBitIfNeeded(path: targetPath)
            return targetPath
        }

        let downloadURL =
            "https://github.com/testit-tms/sync-storage-public/releases/download/\(version)/\(fileName)"
        try downloadFile(from: downloadURL, to: targetPath)
        setExecutableBitIfNeeded(path: targetPath)
        return targetPath
    }

    private func executableFileName(version: String) throws -> String {
        #if os(Windows)
        let osPart = "windows"
        #elseif os(macOS)
        let osPart = "darwin"
        #elseif os(Linux)
        let osPart = "linux"
        #else
        throw SyncStorageError.unsupportedPlatform("unknown OS")
        #endif

        let archPart: String
        #if arch(x86_64)
        archPart = "amd64"
        #elseif arch(arm64)
        archPart = "arm64"
        #else
        throw SyncStorageError.unsupportedPlatform("unsupported architecture")
        #endif

        var name = "syncstorage-\(version)-\(osPart)_\(archPart)"
        #if os(Windows)
        name += ".exe"
        #endif
        return name
    }

    private func downloadFile(from urlString: String, to targetPath: String) throws {
        guard let url = URL(string: urlString) else {
            throw SyncStorageError.downloadFailed("invalid url: \(urlString)")
        }

        let semaphore = DispatchSemaphore(value: 0)
        var resultError: Error?
        var resultData: Data?
        var resultResponse: URLResponse?

        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 60)
        URLSession.shared.dataTask(with: request) { data, response, error in
            resultData = data
            resultResponse = response
            resultError = error
            semaphore.signal()
        }.resume()

        semaphore.wait()

        if let error = resultError {
            throw SyncStorageError.downloadFailed(error.localizedDescription)
        }

        if let http = resultResponse as? HTTPURLResponse, http.statusCode != 200 {
            let body = resultData.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            throw SyncStorageError.downloadFailed("HTTP \(http.statusCode): \(body)")
        }

        do {
            try (resultData ?? Data()).write(to: URL(fileURLWithPath: targetPath), options: .atomic)
        } catch {
            throw SyncStorageError.downloadFailed(error.localizedDescription)
        }
    }

    private func setExecutableBitIfNeeded(path: String) {
        #if os(Windows)
        // no-op
        #else
        do {
            var attrs = try FileManager.default.attributesOfItem(atPath: path)
            if let permissions = attrs[.posixPermissions] as? NSNumber {
                let current = permissions.intValue
                let desired = current | 0o111
                if desired != current {
                    attrs[.posixPermissions] = NSNumber(value: desired)
                    try FileManager.default.setAttributes(attrs, ofItemAtPath: path)
                }
            } else {
                try FileManager.default.setAttributes(
                    [.posixPermissions: NSNumber(value: 0o755)],
                    ofItemAtPath: path
                )
            }
        } catch {
            // best-effort
        }
        #endif
    }

    private static func isVerboseLoggingEnabled() -> Bool {
        guard let value = ProcessInfo.processInfo.environment["TMS_SYNC_STORAGE_VERBOSE"]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(),
            !value.isEmpty
        else {
            return false
        }
        return value == "true" || value == "1" || value == "yes"
    }

    private func readOutputAsync(from pipe: Pipe) {
        let handle = pipe.fileHandleForReading
        handle.readabilityHandler = { fileHandle in
            let data = fileHandle.availableData
            if data.isEmpty { return }
            if let text = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                !text.isEmpty {
                Self.logger.info("SyncStorage output: \(text, privacy: .public)")
            }
        }
    }
}

fileprivate extension Process {
    func waitUntilExitTimeout(seconds: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        return !isRunning
    }
}

#else

final class SyncStorageRunner {
    init(
        testRunId: String,
        port: Int,
        baseURL: String,
        privateToken: String,
        projectId: String,
        syncStoragePath: String?
    ) throws {}
    func start() -> Bool { false }
    func stop() {}
    func setWorkerStatus(_ status: String) {}
    func completeProcessing() {}
    func sendInProgressTestResult(autoTestExternalId: String, statusCode: String, startedOn: String) -> Bool {
        false
    }
    func updateTestRunId(_ testRunId: String) {}
    func isMasterWorker() -> Bool { false }
}

#endif
