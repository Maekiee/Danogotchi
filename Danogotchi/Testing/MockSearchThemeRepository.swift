#if DEBUG
    import Foundation
    import IssueReporting

    struct MockSearchThemeRepository: SearchThemeRepository {
        var searchPhotosHandler: @Sendable (String, Int) async throws -> ThemePhotoPage = { _, _ in
            reportIssue("SearchThemeRepository.searchPhotos is unimplemented")
            throw UnimplementedError()
        }

        func searchPhotos(query: String, page: Int) async throws -> ThemePhotoPage {
            try await searchPhotosHandler(query, page)
        }
    }
#endif
