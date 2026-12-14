import Foundation
import OSLog

enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.maekie.Danogotchi"
    static let lifecycle = Logger(subsystem: subsystem, category: "Lifecycle")
    static let database = Logger(subsystem: subsystem, category: "Database")
    static let network = Logger(subsystem: subsystem, category: "Network")
    static let push = Logger(subsystem: subsystem, category: "Push")
    static let ui = Logger(subsystem: subsystem, category: "UI")
}
