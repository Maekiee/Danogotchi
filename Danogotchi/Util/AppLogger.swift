import Foundation
import OSLog

public enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.maekie.Danogotchi"
    public static let lifecycle = Logger(subsystem: subsystem, category: "Lifecycle")
    public static let database = Logger(subsystem: subsystem, category: "Database")
    public static let network = Logger(subsystem: subsystem, category: "Network")
    public static let push = Logger(subsystem: subsystem, category: "Push")
    public static let ui = Logger(subsystem: subsystem, category: "UI")
}

extension Logger {
    /// 민감 정보를 지운 에러와 함께 실패 로그
    public func failure(_ message: String, _ error: Error) {
        self.error("\(message, privacy: .public): \(String(describing: CrashReporter.sanitized(error)), privacy: .public)")
    }
}
