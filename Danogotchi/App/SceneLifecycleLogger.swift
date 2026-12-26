import SwiftUI
import Util

/// 크래시 리포트에 남기는 씬 상태 기록
struct SceneLifecycleLogger: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.onChange(of: scenePhase, initial: true) { old, new in
            Self.messages(from: old, to: new).forEach(CrashReporter.log)
        }
    }

    /// 첫 호출은 두 값이 같으므로 백그라운드에서 시작한 것으로 처리
    nonisolated static func messages(from old: ScenePhase, to new: ScenePhase) -> [String] {
        let old = old == new ? .background : old
        guard old != new else { return [] }
        var messages = old == .background ? ["scene: foreground"] : []
        if new == .active { messages.append("scene: active") }
        if new == .background { messages.append("scene: background") }
        return messages
    }
}
