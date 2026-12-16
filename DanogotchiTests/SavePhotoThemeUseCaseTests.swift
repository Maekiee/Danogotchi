import CoreGraphics
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class SavePhotoThemeUseCaseTests {
    @Test func executePassesImageDataAndCropToRepository() async throws {
        let repository = RecordingThemeImageRepository()
        let crop = try #require(PhotoThemeCrop(CGRect(x: 0.1, y: 0.2, width: 0.5, height: 0.6)))
        let data = Data([0x01, 0x02])
        let analytics = SpyAnalyticsTracker()

        try await DefaultSavePhotoThemeUseCase(themeImageRepository: repository, analytics: analytics).execute(imageData: data, crop: crop)

        #expect(repository.savedPhotos.count == 1)
        #expect(repository.savedPhotos.first?.data == data)
        #expect(repository.savedPhotos.first?.crop == crop)
        #expect(analytics.events == [.themeSaved(source: .photo)])
    }

    @Test func executePropagatesRepositoryFailure() async throws {
        let repository = RecordingThemeImageRepository()
        repository.error = CocoaError(.fileWriteOutOfSpace)
        let crop = try #require(PhotoThemeCrop(CGRect(x: 0, y: 0, width: 1, height: 1)))
        let analytics = SpyAnalyticsTracker()
        do {
            try await DefaultSavePhotoThemeUseCase(themeImageRepository: repository, analytics: analytics).execute(
                imageData: Data(),
                crop: crop
            )
            Issue.record("Expected failure")
        } catch let error as CocoaError {
            #expect(error.code == .fileWriteOutOfSpace)
        } catch { Issue.record("Unexpected error: \(error)") }
        #expect(analytics.events.isEmpty)
    }
}

private final class RecordingThemeImageRepository: ThemeImageRepository {
    private(set) var savedPhotos: [(data: Data, crop: PhotoThemeCrop)] = []
    var error: Error?

    var storedImageChanged: AsyncStream<URL?> { AsyncStream { $0.finish() } }
    var lastSelectedRawUrl: String? { nil }
    func storedImageFileURL() -> URL? { nil }

    func replace(rawUrl _: String) async throws {
        Issue.record("URL 저장 경로는 쓰지 않는다")
    }

    func replace(imageData: Data, crop: PhotoThemeCrop) async throws {
        if let error { throw error }
        savedPhotos.append((imageData, crop))
    }
}
