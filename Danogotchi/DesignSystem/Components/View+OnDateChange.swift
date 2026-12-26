import Combine
import SwiftUI

extension View {
    /// 앱 복귀, 날짜 변경, 시간대 변경 때 실행한다
    public func onDateChange(_ action: @escaping () -> Void) -> some View {
        onSceneActive(action)
            .onReceive(
                NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
                    .merge(with: NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange))
                    .receive(on: DispatchQueue.main)
            ) { _ in action() }
    }
}
