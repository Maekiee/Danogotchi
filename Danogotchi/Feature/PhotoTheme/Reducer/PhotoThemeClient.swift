import ComposableArchitecture
import Foundation

@DependencyClient
struct PhotoThemeClient {
    var save: @Sendable (_ imageData: Data, _ crop: PhotoThemeCrop) async throws -> Void
    var reportError: @Sendable (_ error: Error) -> Void
    var previewPixelSize: @MainActor @Sendable () -> Int = { 0 }
}

extension PhotoThemeClient: TestDependencyKey {
    static let testValue = Self()
}

extension DependencyValues {
    var photoThemeClient: PhotoThemeClient {
        get { self[PhotoThemeClient.self] }
        set { self[PhotoThemeClient.self] = newValue }
    }
}
