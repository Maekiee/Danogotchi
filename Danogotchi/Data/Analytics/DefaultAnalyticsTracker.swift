import Domain
import Foundation
import Util

struct DefaultAnalyticsTracker: AnalyticsTracking {
    func track(_ event: AnalyticsEvent) {
        AnalyticsReporter.track(name: event.name, properties: event.properties.mapValues(\.base))
    }
}
