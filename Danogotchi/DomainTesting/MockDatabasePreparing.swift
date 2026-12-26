#if DEBUG
    import Domain
    import Foundation
    import IssueReporting

    @MainActor
    struct MockDatabasePreparing: DatabasePreparing {
        var prepareIfNeededHandler: @MainActor @Sendable () throws -> Void = {
            reportIssue("DatabasePreparing.prepareIfNeeded is unimplemented")
            throw UnimplementedError()
        }

        func prepareIfNeeded() throws {
            try prepareIfNeededHandler()
        }
    }
#endif
