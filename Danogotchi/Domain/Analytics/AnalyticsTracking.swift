import Foundation

/// 사용 지표 이벤트 전송, UseCase는 성공한 뒤에만 호출
@MainActor
public protocol AnalyticsTracking: Sendable {
    func track(_ event: AnalyticsEvent)
}

/// 이벤트를 보내지 않을 곳(온보딩 내부 호출·테스트)에 넘기는 구현
public struct NoopAnalyticsTracker: AnalyticsTracking {
    public init() {}

    public func track(_: AnalyticsEvent) {}
}
