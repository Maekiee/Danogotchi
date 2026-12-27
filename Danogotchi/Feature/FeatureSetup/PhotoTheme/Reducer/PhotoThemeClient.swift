import ComposableArchitecture
import Domain
import Foundation

@DependencyClient
public struct PhotoThemeClient: Sendable {
    var save: @Sendable (_ imageData: Data, _ crop: PhotoThemeCrop) async throws -> Void
    var reportError: @Sendable (_ error: Error) -> Void
    var previewPixelSize: @MainActor @Sendable () -> Int = { 0 }
}

extension PhotoThemeClient: TestDependencyKey {
    public static let testValue = Self()
}

extension PhotoThemeClient {
    public static func live(
        savePhotoThemeUseCase: SavePhotoThemeUseCase,
        previewPixelSize: @escaping @MainActor @Sendable () -> Int,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            save: { try await savePhotoThemeUseCase.execute(imageData: $0, crop: $1) },
            reportError: reportError,
            previewPixelSize: previewPixelSize
        )
    }
}

extension DependencyValues {
    public var photoThemeClient: PhotoThemeClient {
        get { self[PhotoThemeClient.self] }
        set { self[PhotoThemeClient.self] = newValue }
    }
}
