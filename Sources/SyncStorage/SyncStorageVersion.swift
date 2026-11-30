import Foundation

/// Parsed Sync Storage release tag: `vMAJOR.MINOR.PATCH` or `vMAJOR.MINOR.PATCH-tms-CHANNEL`.
struct SyncStorageVersionConstraint: Equatable {
    let major: Int
    let minor: Int
    let patch: Int
    /// Empty = numeric-only channel (excludes `-tms-*` tags).
    let tmsChannel: String
    let raw: String
}

enum SyncStorageVersion {
    // Numbered groups keep older Swift toolchains happy (no named captures required).
    private static let tagPattern = #"^v?(\d+)\.(\d+)\.(\d+)(?:-tms-([\d.]+))?$"#

    static func parse(_ tag: String) throws -> SyncStorageVersionConstraint {
        let trimmed = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw SyncStorageError.invalidConfiguration("Sync Storage version is empty")
        }
        guard let regex = try? NSRegularExpression(pattern: tagPattern),
              let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
              match.numberOfRanges >= 4,
              let majorRange = Range(match.range(at: 1), in: trimmed),
              let minorRange = Range(match.range(at: 2), in: trimmed),
              let patchRange = Range(match.range(at: 3), in: trimmed),
              let major = Int(trimmed[majorRange]),
              let minor = Int(trimmed[minorRange]),
              let patch = Int(trimmed[patchRange])
        else {
            throw SyncStorageError.invalidConfiguration(
                "Unsupported Sync Storage version: \(trimmed)"
            )
        }
        var channel = ""
        if match.numberOfRanges >= 5, match.range(at: 4).location != NSNotFound,
           let channelRange = Range(match.range(at: 4), in: trimmed) {
            channel = String(trimmed[channelRange])
        }
        let raw = trimmed.hasPrefix("v") ? trimmed : "v\(trimmed)"
        return SyncStorageVersionConstraint(
            major: major,
            minor: minor,
            patch: patch,
            tmsChannel: channel,
            raw: raw
        )
    }

    static func normalizedTag(_ v: SyncStorageVersionConstraint) -> String {
        let base = "v\(v.major).\(v.minor).\(v.patch)"
        return v.tmsChannel.isEmpty ? base : "\(base)-tms-\(v.tmsChannel)"
    }

    static func matchesChannel(_ a: SyncStorageVersionConstraint, _ b: SyncStorageVersionConstraint) -> Bool {
        a.tmsChannel == b.tmsChannel
    }

    static func sameMinorLine(_ a: SyncStorageVersionConstraint, _ b: SyncStorageVersionConstraint) -> Bool {
        a.major == b.major && a.minor == b.minor
    }

    static func compareSemver(_ a: SyncStorageVersionConstraint, _ b: SyncStorageVersionConstraint) -> Int {
        if a.major != b.major { return a.major - b.major }
        if a.minor != b.minor { return a.minor - b.minor }
        return a.patch - b.patch
    }
}
