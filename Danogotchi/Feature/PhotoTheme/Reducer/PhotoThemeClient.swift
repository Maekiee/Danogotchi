import ComposableArchitecture
import Foundation

@DependencyClient
struct PhotoThemeClient {
    var save: @Sendable (_ imageData: Data, _ crop: PhotoThemeCrop) async throws -> Void
    var reportError: @Sendable (_ error: Error) -> Void
    /// 미리보기 디코딩 최대 픽셀 크기, 화면이 배치된 뒤에 정해지므로 쓸 때 읽는다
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
