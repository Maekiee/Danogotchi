import Foundation
import XCTest
@testable import Danogotchi

/// 실제 Unsplash 응답이 아직 DTO로 디코딩되고, CDN 이미지가 테마 파일로 저장되는지 본다
/// 실행: TEST_RUNNER_LIVE_TESTS=1 xcodebuild … test -only-testing:DanogotchiTests/DefaultSearchThemeRepositoryLiveTests
final class DefaultSearchThemeRepositoryLiveTests: XCTestCase {
    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["LIVE_TESTS"] == "1", "LIVE_TESTS=1일 때만 실제 서버를 호출한다")
    }

    func test_live_searchReturnsPhotosAndFirstPhotoSavesAsTheme() async throws {
        let apiClient = DefaultApiClient()
        let result = try await DefaultSearchThemeRepository(apiClient: apiClient).searchPhotos(query: "travel", page: 1)
        XCTAssertGreaterThan(result.total, 0)
        let photo = try XCTUnwrap(result.results.first)
        XCTAssertNotNil(URL(string: photo.urls.small))

        // 포맷 협상(fm)까지 거쳐 실제 이미지가 임시 폴더에 저장된다
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let settings = TestUserSettings()
        let themeRepository = DefaultThemeImageRepository(
            apiClient: apiClient,
            storage: ImageFileStorage(directoryName: "ThemeImage", fileManager: RootedFileManager(root: root)),
            userSettings: settings,
            targetPixelSize: CGSize(width: 1179, height: 2556)
        )
        try await themeRepository.replace(rawUrl: photo.urls.raw)

        XCTAssertEqual(settings.currentThemeUrl, photo.urls.raw)
        let file = try XCTUnwrap(themeRepository.storedImageFileURL())
        XCTAssertNotNil(ImageDecoder.validate(try Data(contentsOf: file)))
    }
}

/// 저장 위치를 테스트 임시 폴더로 돌린다 — 앱의 실제 테마 파일을 건드리지 않게
private final class RootedFileManager: FileManager, @unchecked Sendable {
    let root: URL
    init(root: URL) { self.root = root; super.init() }
    override func url(for directory: FileManager.SearchPathDirectory, in domain: FileManager.SearchPathDomainMask,
                      appropriateFor url: URL?, create shouldCreate: Bool) throws -> URL {
        root
    }
}
