#if DEBUG
    import Domain
    import Foundation
    import IssueReporting

    @MainActor
    struct MockLocationProviding: LocationProviding {
        var currentCoordinateHandler: @MainActor @Sendable () async throws -> Coordinate = {
            reportIssue("LocationProviding.currentCoordinate is unimplemented")
            throw UnimplementedError()
        }

        func currentCoordinate() async throws -> Coordinate {
            try await currentCoordinateHandler()
        }
    }
#endif
