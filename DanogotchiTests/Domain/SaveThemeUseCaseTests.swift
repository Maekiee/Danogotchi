import ConcurrencyExtras
@testable import Domain
@testable import DomainTesting
import Foundation
import Testing

@MainActor
final class SaveThemeUseCaseTests {
    private let rawURL = "https://images.example.test/a"
    private let analytics = MockAnalyticsTracking(trackHandler: { _ in })

    @Test func executePassesRawUrlToRepository() async throws {
        let repository = MockThemeImageRepository(replaceRawUrlHandler: { _ in })

        try await DefaultSaveThemeUseCase(themeImageRepository: repository, analytics: analytics).execute(rawUrl: rawURL)

        #expect(repository.replaceRawUrlCalls.value == [rawURL])
        #expect(analytics.trackCalls.value == [.themeSaved(source: .search)])
    }

    @Test func executePropagatesRepositoryFailure() async {
        let repository = MockThemeImageRepository(replaceRawUrlHandler: { _ in throw URLError(.timedOut) })
        let useCase = DefaultSaveThemeUseCase(themeImageRepository: repository, analytics: analytics)

        await #expect(throws: URLError(.timedOut)) { try await useCase.execute(rawUrl: rawURL) }
        #expect(analytics.trackCalls.value.isEmpty)
    }
}
