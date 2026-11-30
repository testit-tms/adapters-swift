import Foundation

enum SyncStorageError: LocalizedError {
    case invalidConfiguration(String)
    case downloadFailed(String)
    case processStartFailed(String)
    case startupTimeout
    case unsupportedPlatform(String)

    var errorDescription: String? {
        switch self {
        case .invalidConfiguration(let message):
            return "SyncStorageRunner: invalid configuration: \(message)"
        case .downloadFailed(let message):
            return "SyncStorageRunner: download failed: \(message)"
        case .processStartFailed(let message):
            return "SyncStorageRunner: process start failed: \(message)"
        case .startupTimeout:
            return "SyncStorageRunner: startup timeout"
        case .unsupportedPlatform(let message):
            return "SyncStorageRunner: unsupported platform: \(message)"
        }
    }
}
