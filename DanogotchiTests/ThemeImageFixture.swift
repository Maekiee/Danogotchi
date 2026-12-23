@testable import Danogotchi
import Testing
import UIKit

let screenPixelSize = CGSize(width: 1179, height: 2556)

@MainActor
func assertPreviousImage(_ fixture: ThemeImageFixture, sourceLocation: SourceLocation = #_sourceLocation) throws {
    #expect(fixture.userInfo.currentThemeImageFileName == "previous.png", sourceLocation: sourceLocation)
    #expect(fixture.userInfo.currentThemeUrl == "https://images.example.test/previous?ixid=test", sourceLocation: sourceLocation)
    #expect(try (Data(contentsOf: fixture.previousFile)) == fixture.previousData, sourceLocation: sourceLocation)
}

@MainActor
func imageData(color: UIColor) -> Data {
    UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).pngData { context in
        color.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
    }
}

@MainActor
final class ThemeImageFixture {
    let root: URL
    let fileManager: TemporaryImageFileManager
    let api: ImageApiStub
    let userInfo = FakeUserSettingsRepository()
    let repository: DefaultThemeImageRepository
    let previousFile: URL
    let previousData = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).pngData { context in
        UIColor.red.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
    }

    init(responses: [Result<Data, Error>], requestReceived: TestExpectation? = nil) throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        fileManager = TemporaryImageFileManager(root: root)
        api = ImageApiStub(responses, requestReceived: requestReceived)
        let storage = ImageFileStorage(directoryName: "ThemeImage", fileManager: fileManager)
        previousFile = try storage.save(previousData, fileName: "previous.png")
        userInfo.currentThemeUrl = "https://images.example.test/previous?ixid=test"
        userInfo.currentThemeImageFileName = "previous.png"
        repository = DefaultThemeImageRepository(
            apiClient: api,
            storage: storage,
            userSettings: userInfo,
            targetPixelSize: { screenPixelSize }
        )
    }

    func cleanup() { try? FileManager.default.removeItem(at: root) }
}
