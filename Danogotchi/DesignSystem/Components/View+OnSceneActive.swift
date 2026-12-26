import SwiftUI

extension View {
    /// 앱이 백그라운드에 갔다가 다시 활성 상태가 될 때 실행한다
    public func onSceneActive(_ action: @escaping () -> Void) -> some View {
        modifier(SceneActiveModifier(action: action))
    }
}

/// scenePhase를 이 modifier만 읽어 화면 body가 장면 상태에 의존하지 않게 한다
private struct SceneActiveModifier: ViewModifier {
    let action: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    @State private var wentToBackground = false

    func body(content: Content) -> some View {
        content.onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                wentToBackground = true

            case .active where wentToBackground:
                wentToBackground = false
                action()

            default:
                break
            }
        }
    }
}
