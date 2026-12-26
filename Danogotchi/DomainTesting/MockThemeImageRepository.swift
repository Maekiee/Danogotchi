#if DEBUG
    import ConcurrencyExtras
    import Domain
    import Foundation
    import IssueReporting

    @MainActor
    struct MockThemeImageRepository: ThemeImageRepository {
        var storedImageChangedHandler: @MainActor @Sendable () -> AsyncStream<URL?> = {
            reportIssue("ThemeImageRepository.storedImageChanged is unimplemented")
            return .finished
        }

        var lastSelectedRawUrlHandler: @MainActor @Sendable () -> String? = {
            reportIssue("ThemeImageRepository.lastSelectedRawUrl is unimplemented")
            return nil
        }

        var replaceRawUrlHandler: @MainActor @Sendable (String) async throws -> Void = { _ in
            reportIssue("ThemeImageRepository.replaceRawUrl is unimplemented")
            throw UnimplementedError()
        }

        var replaceImageDataHandler: @MainActor @Sendable (Data, PhotoThemeCrop) async throws -> Void = { _, _ in
            reportIssue("ThemeImageRepository.replaceImageData is unimplemented")
            throw UnimplementedError()
        }

        var storedImageFileURLHandler: @MainActor @Sendable () -> URL? = {
            reportIssue("ThemeImageRepository.storedImageFileURL is unimplemented")
            return nil
        }

        let replaceRawUrlCalls = LockIsolated<[String]>([])

        var storedImageChanged: AsyncStream<URL?> { storedImageChangedHandler() }

        var lastSelectedRawUrl: String? { lastSelectedRawUrlHandler() }

        func replace(rawUrl: String) async throws {
            replaceRawUrlCalls.withValue { $0.append(rawUrl) }
            try await replaceRawUrlHandler(rawUrl)
        }

        func replace(imageData: Data, crop: PhotoThemeCrop) async throws {
            try await replaceImageDataHandler(imageData, crop)
        }

        func storedImageFileURL() -> URL? {
            storedImageFileURLHandler()
        }
    }
#endif
