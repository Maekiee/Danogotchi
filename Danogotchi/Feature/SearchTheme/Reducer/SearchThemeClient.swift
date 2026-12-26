import ComposableArchitecture
import Domain
import Foundation

@DependencyClient
struct SearchThemeClient {
    var search: @Sendable (_ query: String, _ page: Int) async throws -> ThemePhotoPage
    var save: @Sendable (_ rawURL: String) async throws -> Void
    var reportError: @Sendable (Error) -> Void
}

extension SearchThemeClient: TestDependencyKey {
    static let testValue = Self()
}

extension SearchThemeClient {
    static func live(
        searchThemeUseCase: SearchThemeUseCase,
        saveThemeUseCase: SaveThemeUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            search: { try await searchThemeUseCase.execute(query: $0, page: $1) },
            save: { try await saveThemeUseCase.execute(rawUrl: $0) },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    var searchThemeClient: SearchThemeClient {
        get { self[SearchThemeClient.self] }
        set { self[SearchThemeClient.self] = newValue }
    }
}
