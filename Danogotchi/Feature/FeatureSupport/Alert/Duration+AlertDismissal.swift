/// 알림 버튼으로 다시 시도할 때 기다리는 시간. 알림이 닫히는 중에 새 알림을 설정하면 SwiftUI가 띄우지 않는다
extension Duration {
    // shortcut: 닫힘이 끝난 시점을 알 수 없어 0.5초로 가정, SwiftUI가 알려 주면 교체
    public static let alertDismissal = Duration.milliseconds(500)
}
