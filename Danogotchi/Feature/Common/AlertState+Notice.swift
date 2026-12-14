import ComposableArchitecture

extension AlertState {
    /// 제목 "알림"과 확인 버튼 하나
    static func notice(_ message: TextState) -> Self {
        Self {
            TextState("알림")
        } actions: {
            ButtonState { TextState("확인") }
        } message: {
            message
        }
    }
}
