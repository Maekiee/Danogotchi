@testable import Danogotchi
import Foundation

/// 보낸 이벤트를 순서대로 기록
final class SpyAnalyticsTracker: AnalyticsTracking {
    private(set) var events: [AnalyticsEvent] = []

    func track(_ event: AnalyticsEvent) {
        events.append(event)
    }
}
