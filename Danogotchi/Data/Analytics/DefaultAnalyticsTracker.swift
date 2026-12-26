import Domain
import Foundation
import Util

public struct DefaultAnalyticsTracker: AnalyticsTracking {
    public init() {}

    public func track(_ event: AnalyticsEvent) {
        AnalyticsReporter.track(name: event.name, properties: event.properties.mapValues(\.base))
    }
}
