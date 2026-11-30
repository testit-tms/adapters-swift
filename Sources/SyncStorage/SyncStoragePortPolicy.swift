import Foundation

enum SyncStoragePortAction: Equatable {
    case startNew
    case attach
    case tryNext
}

enum SyncStoragePortPolicy {
    static let defaultPort = 49152
    static let defaultPortMaxBump = 10

    static func resolvePortAction(
        healthOk: Bool,
        runningTestRunId: String?,
        myTestRunId: String
    ) -> SyncStoragePortAction {
        if !healthOk { return .startNew }
        guard let runningTestRunId, !runningTestRunId.isEmpty else { return .attach }
        if runningTestRunId == myTestRunId { return .attach }
        return .tryNext
    }

    static func resolvePortMaxBump(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> Int {
        let raw = environment["SYNC_STORAGE_PORT_MAX_BUMP"] ?? environment["TMS_SYNC_STORAGE_PORT_MAX_BUMP"]
        if let raw, let value = Int(raw), value >= 0 { return value }
        return defaultPortMaxBump
    }
}
