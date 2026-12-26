import ConcurrencyExtras
import CoreGraphics
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class SavePhotoThemeUseCaseTests {
    private let analytics = MockAnalyticsTracking(trackHandler: { _ in })

    @Test func executePassesImageDataAndCropToRepository() async throws {
        let crop = try #require(PhotoThemeCrop(CGRect(x: 0.1, y: 0.2, width: 0.5, height: 0.6)))
        let data = Data([0x01, 0x02])
        let saved = LockIsolated<[(data: Data, crop: PhotoThemeCrop)]>([])
        let repository = MockThemeImageRepository(replaceImageDataHandler: { data, crop in
            saved.withValue { $0.append((data, crop)) }
        })

        try await DefaultSavePhotoThemeUseCase(themeImageRepository: repository, analytics: analytics)
            .execute(imageData: data, crop: crop)

        #expect(saved.value.map(\.data) == [data])
        #expect(saved.value.map(\.crop) == [crop])
        #expect(analytics.trackCalls.value == [.themeSaved(source: .photo)])
    }

    @Test func executePropagatesRepositoryFailure() async throws {
        let crop = try #require(PhotoThemeCrop(CGRect(x: 0, y: 0, width: 1, height: 1)))
        let repository = MockThemeImageRepository(replaceImageDataHandler: { _, _ in throw CocoaError(.fileWriteOutOfSpace) })
        let useCase = DefaultSavePhotoThemeUseCase(themeImageRepository: repository, analytics: analytics)

        await #expect(throws: CocoaError(.fileWriteOutOfSpace)) {
            try await useCase.execute(imageData: Data(), crop: crop)
        }
        #expect(analytics.trackCalls.value.isEmpty)
    }
}
