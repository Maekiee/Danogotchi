import Foundation

struct DefaultAnalyticsTracker: AnalyticsTracking {
    func track(_ event: AnalyticsEvent) {
        // SDK가 JSON으로 바꿀 수 있게 AnyHashable을 원래 값으로 풀어 넘김
        AnalyticsReporter.track(name: event.name, properties: event.properties.mapValues(\.base))
    }
}
