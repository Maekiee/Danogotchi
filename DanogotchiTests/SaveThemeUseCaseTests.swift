@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class SaveThemeUseCaseTests {
    @Test func executePassesRawUrlToRepository() async throws {
        let repository = RecordingThemeImageRepository()
        let analytics = SpyAnalyticsTracker()
        try await DefaultSaveThemeUseCase(themeImageRepository: repository, analytics: analytics)
            .execute(rawUrl: "https://images.example.test/a")
        #expect(repository.savedRawUrls == ["https://images.example.test/a"])
        #expect(analytics.events == [.themeSaved(source: .search)])
    }

    @Test func executePropagatesRepositoryFailure() async throws {
        let repository = RecordingThemeImageRepository()
        repository.error = NetworkError.unauthorized
        let analytics = SpyAnalyticsTracker()
        do {
            try await DefaultSaveThemeUseCase(themeImageRepository: repository, analytics: analytics)
                .execute(rawUrl: "https://images.example.test/a")
            Issue.record("Expected failure")
        } catch NetworkError.unauthorized {
        } catch { Issue.record("Unexpected error: \(error)") }
        #expect(analytics.events.isEmpty)
    }
}

private final class RecordingThemeImageRepository: ThemeImageRepository {
    private(set) var savedRawUrls: [String] = []
    var error: Error?

    var storedImageChanged: AsyncStream<URL?> { AsyncStream { $0.finish() } }
    var lastSelectedRawUrl: String? { nil }
    func storedImageFileURL() -> URL? { nil }

    func replace(rawUrl: String) async throws {
        if let error { throw error }
        savedRawUrls.append(rawUrl)
    }

    func replace(imageData _: Data, crop _: PhotoThemeCrop) async throws {
        Issue.record("사진 저장 경로는 쓰지 않는다")
    }
}
