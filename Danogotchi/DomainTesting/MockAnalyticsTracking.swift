#if DEBUG
    import ConcurrencyExtras
    import Domain
    import Foundation
    import IssueReporting

    @MainActor
    struct MockAnalyticsTracking: AnalyticsTracking {
        var trackHandler: @MainActor @Sendable (AnalyticsEvent) -> Void = { _ in
            reportIssue("AnalyticsTracking.track is unimplemented")
        }

        let trackCalls = LockIsolated<[AnalyticsEvent]>([])

        func track(_ event: AnalyticsEvent) {
            trackCalls.withValue { $0.append(event) }
            trackHandler(event)
        }
    }
#endif
