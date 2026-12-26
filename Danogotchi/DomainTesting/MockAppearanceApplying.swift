#if DEBUG
    import ConcurrencyExtras
    import Domain
    import Foundation
    import IssueReporting

    @MainActor
    struct MockAppearanceApplying: AppearanceApplying {
        var applyHandler: @MainActor @Sendable (AppearanceMode) -> Void = { _ in
            reportIssue("AppearanceApplying.apply is unimplemented")
        }

        let applyCalls = LockIsolated<[AppearanceMode]>([])

        func apply(_ mode: AppearanceMode) {
            applyCalls.withValue { $0.append(mode) }
            applyHandler(mode)
        }
    }
#endif
