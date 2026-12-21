@testable import Danogotchi
import SwiftUI
import Testing

struct SceneLifecycleLoggerTests {
    @Test(arguments: [
        (ScenePhase.inactive, ScenePhase.inactive, ["scene: foreground"]),
        (.inactive, .active, ["scene: active"]),
        (.active, .inactive, []),
        (.inactive, .background, ["scene: background"]),
        (.active, .background, ["scene: background"]),
        (.background, .inactive, ["scene: foreground"]),
        (.background, .active, ["scene: foreground", "scene: active"]),
        (.background, .background, [])
    ])
    func logsSameEventsAsSceneNotifications(old: ScenePhase, new: ScenePhase, expected: [String]) {
        #expect(SceneLifecycleLogger.messages(from: old, to: new) == expected)
    }
}
