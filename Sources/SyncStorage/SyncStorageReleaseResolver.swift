import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import os.log

/// Resolves the newest Sync Storage patch on the floor's major.minor + channel.
enum SyncStorageReleaseResolver {
    private static let releasesURL =
        "https://api.github.com/repos/testit-tms/sync-storage-public/releases?per_page=100"
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "TestItAdapter",
        category: "SyncStorageReleaseResolver"
    )

    /// Newest matching tag, or the normalized floor on API/list failure.
    static func resolveLatest(floorConstraint: String) -> String {
        guard let floor = try? SyncStorageVersion.parse(floorConstraint) else {
            return floorConstraint.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        do {
            let tags = try fetchReleaseTags()
            if let selected = selectLatest(floor: floor, tags: tags) {
                let channel = floor.tmsChannel.isEmpty ? "numeric" : "tms-\(floor.tmsChannel)"
                logger.info(
                    "Sync Storage: resolved \(SyncStorageVersion.normalizedTag(floor), privacy: .public) → \(selected, privacy: .public) (channel=\(channel, privacy: .public))"
                )
                return selected
            }
            logger.warning(
                "Sync Storage: no matching release for \(SyncStorageVersion.normalizedTag(floor), privacy: .public), using floor"
            )
        } catch {
            logger.warning(
                "Sync Storage: failed to resolve latest for \(SyncStorageVersion.normalizedTag(floor), privacy: .public), using floor: \(error.localizedDescription, privacy: .public)"
            )
        }
        return SyncStorageVersion.normalizedTag(floor)
    }

    /// Pure selection for unit tests.
    static func selectLatest(floor: SyncStorageVersionConstraint, tags: [String]) -> String? {
        var best: SyncStorageVersionConstraint?
        for tag in tags {
            guard let candidate = try? SyncStorageVersion.parse(tag) else { continue }
            guard SyncStorageVersion.matchesChannel(floor, candidate),
                  SyncStorageVersion.sameMinorLine(floor, candidate),
                  SyncStorageVersion.compareSemver(candidate, floor) >= 0
            else { continue }
            if best == nil || SyncStorageVersion.compareSemver(candidate, best!) > 0 {
                best = candidate
            }
        }
        return best.map(SyncStorageVersion.normalizedTag)
    }

    private static func fetchReleaseTags() throws -> [String] {
        guard let url = URL(string: releasesURL) else {
            throw SyncStorageError.downloadFailed("invalid releases URL")
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("testit-adapters-swift", forHTTPHeaderField: "User-Agent")
        let env = ProcessInfo.processInfo.environment
        if let token = env["GITHUB_TOKEN"] ?? env["GH_TOKEN"], !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let semaphore = DispatchSemaphore(value: 0)
        var resultData: Data?
        var resultError: Error?
        var statusCode = 0
        URLSession.shared.dataTask(with: request) { data, response, error in
            resultData = data
            resultError = error
            statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            semaphore.signal()
        }.resume()
        semaphore.wait()

        if let error = resultError {
            throw error
        }
        guard statusCode < 400 else {
            throw SyncStorageError.downloadFailed(
                "GitHub releases API HTTP \(statusCode)"
            )
        }
        guard let data = resultData,
              let payload = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]]
        else {
            return []
        }
        return payload.compactMap { item in
            if let draft = item["draft"] as? Bool, draft { return nil }
            if let pre = item["prerelease"] as? Bool, pre { return nil }
            return item["tag_name"] as? String
        }
    }
}
