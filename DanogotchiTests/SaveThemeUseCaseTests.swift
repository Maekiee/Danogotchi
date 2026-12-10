@testable import Danogotchi
import Foundation
import XCTest

final class SaveThemeUseCaseTests: XCTestCase {
    func test_executePassesRawUrlToRepository() async throws {
        let repository = RecordingThemeImageRepository()
        let analytics = SpyAnalyticsTracker()
        try await DefaultSaveThemeUseCase(themeImageRepository: repository, analytics: analytics)
            .execute(rawUrl: "https://images.example.test/a")
        XCTAssertEqual(repository.savedRawUrls, ["https://images.example.test/a"])
        XCTAssertEqual(analytics.events, [.themeSaved(source: .search)])
    }

    func test_executePropagatesRepositoryFailure() async {
        let repository = RecordingThemeImageRepository()
        repository.error = NetworkError.unauthorized
        let analytics = SpyAnalyticsTracker()
        do {
            try await DefaultSaveThemeUseCase(themeImageRepository: repository, analytics: analytics)
                .execute(rawUrl: "https://images.example.test/a")
            XCTFail("Expected failure")
        } catch NetworkError.unauthorized {
        } catch { XCTFail("Unexpected error: \(error)") }
        XCTAssertEqual(analytics.events, [])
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
        XCTFail("사진 저장 경로는 쓰지 않는다")
    }
}
