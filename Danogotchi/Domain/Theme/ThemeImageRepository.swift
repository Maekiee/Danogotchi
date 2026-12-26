import Foundation

@MainActor
public protocol ThemeImageRepository: Sendable {
    var storedImageChanged: AsyncStream<URL?> { get }

    var lastSelectedRawUrl: String? { get }

    /// 선택한 사진을 내려받아 저장, 직전 파일 삭제
    func replace(rawUrl: String) async throws

    /// 사진첩 이미지를 선택 영역대로 합성해 저장, 직전 파일 삭제
    func replace(imageData: Data, crop: PhotoThemeCrop) async throws

    /// 저장된 배경 이미지 파일 URL, 파일이 없으면 nil
    func storedImageFileURL() -> URL?
}
