import ComposableArchitecture
import Foundation

extension AlertState {
    /// 확인 버튼 하나. 제목을 주지 않으면 "알림"
    public static func notice(title: TextState = TextState("알림"), _ message: TextState) -> Self {
        Self {
            title
        } actions: {
            ButtonState { TextState("확인") }
        } message: {
            message
        }
    }
}
