import Foundation

@MainActor @Observable
final class DebugLogService {
    static let shared = DebugLogService()

    #if DEBUG
    var isEnabled = true
    #else
    var isEnabled = false
    #endif
    var entries: [LogEntry] = []

    struct LogEntry: Identifiable {
        let id = UUID()
        let timestamp = Date()
        let level: Level
        let message: String

        enum Level: String {
            case info = "INFO"
            case request = "REQ"
            case response = "RESP"
            case error = "ERR"
        }

        var icon: String {
            switch level {
            case .info: return "info.circle"
            case .request: return "arrow.up.circle"
            case .response: return "arrow.down.circle"
            case .error: return "exclamationmark.triangle"
            }
        }
    }

    func log(_ message: String, level: LogEntry.Level = .info) {
        guard isEnabled else { return }
        entries.append(LogEntry(level: level, message: message))
        // Keep last 100 entries
        if entries.count > 100 {
            entries.removeFirst(entries.count - 100)
        }
    }

    func clear() {
        entries.removeAll()
    }
}
