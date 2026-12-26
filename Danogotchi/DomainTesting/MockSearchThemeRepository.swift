#if DEBUG
    import Domain
    import Foundation
    import IssueReporting

    public struct MockSearchThemeRepository: SearchThemeRepository {
        var searchPhotosHandler: @Sendable (String, Int) async throws -> ThemePhotoPage

        public init(
            searchPhotosHandler: @escaping @Sendable (String, Int) async throws -> ThemePhotoPage = { _, _ in
                reportIssue("SearchThemeRepository.searchPhotos is unimplemented")
                throw UnimplementedError()
            }
        ) {
            self.searchPhotosHandler = searchPhotosHandler
        }

        public func searchPhotos(query: String, page: Int) async throws -> ThemePhotoPage {
            try await searchPhotosHandler(query, page)
        }
    }
#endif
