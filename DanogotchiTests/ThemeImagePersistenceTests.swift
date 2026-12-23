import ConcurrencyExtras
@testable import Danogotchi
import ImageIO
import Testing
import UIKit

private let screenPixelSize = CGSize(width: 1179, height: 2556)

private final class TemporaryImageFileManager: FileManager {
    let root: URL
    var failsDirectoryLookup = false
    init(root: URL) { self.root = root; super.init() }
    override func url(for _: FileManager.SearchPathDirectory, in _: FileManager.SearchPathDomainMask,
                      appropriateFor _: URL?, create _: Bool) throws -> URL {
        if failsDirectoryLookup { throw CocoaError(.fileWriteOutOfSpace) }
        return root
    }
}

private actor ImageApiStub: ApiClient {
    private var responses: [Result<Data, Error>]
    private let requestReceived: TestExpectation?
    private(set) var urls: [URL] = []
    init(_ responses: [Result<Data, Error>], requestReceived: TestExpectation? = nil) {
        self.responses = responses
        self.requestReceived = requestReceived
    }

    nonisolated func request<T: Decodable & Sendable>(_: Endpoint, responseType _: T.Type) async throws -> T {
        throw URLError(.unsupportedURL)
    }

    func data(from url: URL) async throws -> Data {
        urls.append(url)
        if let requestReceived, urls.count <= requestReceived.expectedFulfillmentCount {
            requestReceived.fulfill()
        }
        guard !responses.isEmpty else { throw URLError(.badServerResponse) }
        return try responses.removeFirst().get()
    }
}

@Suite(.tags(.integration))
@MainActor
final class ThemeImagePersistenceTests {
    private let rawURL = "https://images.example.test/photo?ixid=test"
    private func fullCrop() throws -> PhotoThemeCrop {
        try #require(PhotoThemeCrop(CGRect(x: 0, y: 0, width: 1, height: 1)))
    }

    @Test func successReplacesBytesPublishesFileAndRemovesPreviousImage() async throws {
        let data = imageData(color: .blue)
        let fixture = try Fixture(responses: [.success(data)])
        defer { fixture.cleanup() }
        let readable = TestExpectation(description: "new file is readable before the previous file is removed")
        fixture.userInfo.willPublishFileName = { [previousFile = fixture.previousFile] fileName in
            guard let fileName else { return }
            let file = previousFile.deletingLastPathComponent().appendingPathComponent(fileName)
            #expect((try? Data(contentsOf: file)) == data)
            #expect(FileManager.default.fileExists(atPath: previousFile.path))
            readable.fulfill()
        }
        let published = TestExpectation(description: "new file is published")
        let images = fixture.repository.storedImageChanged
        let observation = Task {
            for await file in images where file != nil && file != fixture.previousFile {
                published.fulfill()
                break
            }
        }
        defer { observation.cancel() }
        try await fixture.repository.replace(rawUrl: rawURL)
        await fulfillment(of: [readable, published], timeout: 2)
        let file = try #require(fixture.repository.storedImageFileURL())
        #expect(try (Data(contentsOf: file)) == data)
        #expect(file.pathExtension == "png")
        #expect(file != fixture.previousFile)
        #expect(!FileManager.default.fileExists(atPath: fixture.previousFile.path))
        #expect(fixture.userInfo.currentThemeUrl == rawURL)
        let decoded = try #require(ImageDecoder.decode(fileURL: file, maxPixelSize: 4))
        #expect(max(decoded.width, decoded.height) <= 4)
    }

    @Test func failedFirstFormatFallsBackAndPreservesOriginalQuery() async throws {
        let fixture = try Fixture(responses: [.failure(URLError(.cannotDecodeContentData)), .success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        try await fixture.repository.replace(rawUrl: rawURL)
        let urls = await fixture.api.urls
        let queries = urls.compactMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems }
        #expect(queries.map { $0.first(where: { $0.name == "fm" })?.value } == ["heic", "webp"])
        #expect(queries.allSatisfy { $0.contains(URLQueryItem(name: "ixid", value: "test")) })
        #expect(fixture.repository.storedImageFileURL()?.pathExtension == "png")
    }

    @Test func invalidFirstImageAlsoFallsBack() async throws {
        let fixture = try Fixture(responses: [.success(Data("invalid".utf8)), .success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        try await fixture.repository.replace(rawUrl: rawURL)
        let requests = await fixture.api.urls
        #expect(requests.count == 2)
    }

    @Test func downloadFailureKeepsPreviousBytesAndSelection() async throws {
        let fixture = try Fixture(responses: [.failure(URLError(.notConnectedToInternet)), .failure(URLError(.notConnectedToInternet))])
        defer { fixture.cleanup() }
        do {
            try await fixture.repository.replace(rawUrl: rawURL)
            Issue.record("A failed replacement must keep the previous image")
        } catch {}
        try assertPreviousImage(fixture)
    }

    @Test func invalidBytesNeverReplacePreviousImage() async throws {
        let fixture = try Fixture(responses: [.success(Data()), .success(Data("invalid".utf8))])
        defer { fixture.cleanup() }
        do {
            try await fixture.repository.replace(rawUrl: rawURL)
            Issue.record("A failed replacement must keep the previous image")
        } catch {}
        try assertPreviousImage(fixture)
    }

    @Test func fileStorageFailureKeepsPreviousBytesAndSelection() async throws {
        let fixture = try Fixture(responses: [.success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        fixture.fileManager.failsDirectoryLookup = true
        do {
            try await fixture.repository.replace(rawUrl: rawURL)
            Issue.record("A failed replacement must keep the previous image")
        } catch {}
        try assertPreviousImage(fixture)
    }

    @Test func requestUsesScreenPixelsCenterCropAndQuality() async throws {
        let fixture = try Fixture(responses: [.success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        try await fixture.repository.replace(rawUrl: rawURL)
        let urls = await fixture.api.urls
        #expect(urls.count == 1)
        let url = try #require(urls.first)
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        let size = screenPixelSize
        let expected = ["w": String(Int(size.width)), "h": String(Int(size.height)),
                        "fit": "crop", "crop": "center", "fm": "heic", "q": "85", "ixid": "test"]
        for (name, value) in expected {
            #expect(items.filter { $0.name == name }.map(\.value) == [value], "\(name)")
        }
    }

    @Test func legacyQueryIsReplacedForBothFormatAttempts() async throws {
        let fixture = try Fixture(responses: [.failure(URLError(.cannotDecodeContentData)), .success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        let legacyURL = rawURL + "&fm=jpg&q=80&w=4000&h=3000&fit=max&crop=faces&fm=png"
        try await fixture.repository.replace(rawUrl: legacyURL)
        let urls = await fixture.api.urls
        #expect(urls.count == 2)
        let size = screenPixelSize
        for (url, format) in zip(urls, ["heic", "webp"]) {
            let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
            let expected = ["w": String(Int(size.width)), "h": String(Int(size.height)),
                            "fit": "crop", "crop": "center", "fm": format, "q": "85", "ixid": "test"]
            for (name, value) in expected {
                #expect(items.filter { $0.name == name }.map(\.value) == [value], "\(name)")
            }
        }
        #expect(fixture.userInfo.currentThemeUrl == legacyURL)
    }

    @Test func urlWithoutQueryReceivesTransformationParameters() async throws {
        let fixture = try Fixture(responses: [.success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        try await fixture.repository.replace(rawUrl: "https://images.example.test/photo")
        let urls = await fixture.api.urls
        let url = try #require(urls.first)
        #expect(url.path == "/photo")
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        #expect(items.contains(URLQueryItem(name: "fm", value: "heic")))
        #expect(items.contains(URLQueryItem(name: "q", value: "85")))
    }

    @Test func fileWriteFailureKeepsPreviousBytesAndSelection() async throws {
        let fixture = try Fixture(responses: [.success(imageData(color: .blue))])
        let directory = fixture.previousFile.deletingLastPathComponent()
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path)
            fixture.cleanup()
        }
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: directory.path)
        do {
            try await fixture.repository.replace(rawUrl: rawURL)
            Issue.record("A failed replacement must keep the previous image")
        } catch {}
        try assertPreviousImage(fixture)
    }

    @Test func observingStoredImageReadsLocalBytesWithoutDownloading() async throws {
        let request = TestExpectation(description: "stored image must not trigger a download", isInverted: true)
        let fixture = try Fixture(responses: [], requestReceived: request)
        defer { fixture.cleanup() }
        let loaded = TestExpectation(description: "initial local file")
        let useCase = DefaultObserveThemeUseCase(
            themeImageRepository: fixture.repository,
            onRestoreFailed: { Issue.record("recovery must not be attempted: \($0)") }
        )
        let images = useCase.execute()
        let observation = Task {
            for await file in images {
                #expect(file == fixture.previousFile)
                #expect(file.flatMap { try? Data(contentsOf: $0) } == fixture.previousData)
                loaded.fulfill()
            }
        }
        defer { observation.cancel() }
        await fulfillment(of: [loaded, request], timeout: 0.1)
        let urls = await fixture.api.urls
        #expect(urls.isEmpty)
    }

    @Test func missingFileWithoutSavedURLDoesNotAttemptRecovery() async throws {
        let request = TestExpectation(description: "no saved URL must not trigger a download", isInverted: true)
        let fixture = try Fixture(responses: [], requestReceived: request)
        defer { fixture.cleanup() }
        try FileManager.default.removeItem(at: fixture.previousFile)
        fixture.userInfo.currentThemeUrl = nil
        let empty = TestExpectation(description: "initial missing file")
        let useCase = DefaultObserveThemeUseCase(
            themeImageRepository: fixture.repository,
            onRestoreFailed: { Issue.record("recovery must not be attempted: \($0)") }
        )
        let images = useCase.execute()
        let observation = Task {
            for await file in images {
                #expect(file == nil)
                empty.fulfill()
            }
        }
        defer { observation.cancel() }
        await fulfillment(of: [empty, request], timeout: 0.1)
        let urls = await fixture.api.urls
        #expect(urls.isEmpty)
        #expect(fixture.repository.storedImageFileURL() == nil)
    }

    @Test func missingFileIsRestoredAndPublishedFromSavedURL() async throws {
        let data = imageData(color: .blue)
        let fixture = try Fixture(responses: [.success(data)])
        defer { fixture.cleanup() }
        try FileManager.default.removeItem(at: fixture.previousFile)
        let restored = TestExpectation(description: "restored file")
        let useCase = DefaultObserveThemeUseCase(
            themeImageRepository: fixture.repository,
            onRestoreFailed: { Issue.record("successful recovery must not report a failure: \($0)") }
        )
        let images = useCase.execute()
        let observation = Task {
            for await file in images {
                guard let file else { continue }
                #expect(file.isFileURL)
                #expect((try? Data(contentsOf: file)) == data)
                restored.fulfill()
            }
        }
        defer { observation.cancel() }
        await fulfillment(of: [restored], timeout: 2)
        let urls = await fixture.api.urls
        #expect(urls.count == 1)
        #expect(urls.first?.path == "/previous")
        #expect(fixture.userInfo.currentThemeUrl == "https://images.example.test/previous?ixid=test")
        #expect(fixture.repository.storedImageFileURL() != nil)
    }

    @Test func failedRecoveryPreservesSelectionAndObservationAcceptsLaterSave() async throws {
        let attempts = TestExpectation(description: "HEIC and WebP recovery attempts", expectedFulfillmentCount: 2)
        let data = imageData(color: .blue)
        let fixture = try Fixture(responses: [.failure(URLError(.notConnectedToInternet)),
                                              .failure(URLError(.notConnectedToInternet)), .success(data)],
                                  requestReceived: attempts)
        defer { fixture.cleanup() }
        try FileManager.default.removeItem(at: fixture.previousFile)
        let saved = TestExpectation(description: "observation stays active after failed recovery")
        let reported = TestExpectation(description: "failed recovery is reported once")
        let reportedErrors = LockIsolated<[any Error]>([])
        let useCase = DefaultObserveThemeUseCase(
            themeImageRepository: fixture.repository,
            onRestoreFailed: { error in
                reportedErrors.withValue { $0.append(error) }
                reported.fulfill()
            }
        )
        let images = useCase.execute()
        let observation = Task {
            for await file in images {
                guard let file else { continue }
                #expect((try? Data(contentsOf: file)) == data)
                saved.fulfill()
            }
        }
        defer { observation.cancel() }
        await fulfillment(of: [attempts, reported], timeout: 2)
        #expect(reportedErrors.value.count == 1)
        #expect(((reportedErrors.value.first as? DomainError)?.underlying as? URLError)?.code == .notConnectedToInternet)
        #expect(fixture.userInfo.currentThemeImageFileName == "previous.png")
        #expect(fixture.userInfo.currentThemeUrl == "https://images.example.test/previous?ixid=test")
        #expect(fixture.repository.storedImageFileURL() == nil)

        try await fixture.repository.replace(rawUrl: rawURL)
        await fulfillment(of: [saved], timeout: 2)
        let urls = await fixture.api.urls
        #expect(urls.count == 3)
        #expect(fixture.userInfo.currentThemeUrl == rawURL)
    }

    // MARK: - 사진첩에서 고른 이미지

    @Test func localPhotoReplacesBytesClearsRawUrlAndRemovesPreviousImage() async throws {
        let data = imageData(color: .blue)
        let fixture = try Fixture(responses: [])
        defer { fixture.cleanup() }
        let readable = TestExpectation(description: "new file is readable before the previous file is removed")
        fixture.userInfo.willPublishFileName = { [previousFile = fixture.previousFile] fileName in
            guard let fileName else { return }
            let file = previousFile.deletingLastPathComponent().appendingPathComponent(fileName)
            #expect(ImageDecoder.decode(fileURL: file, maxPixelSize: 80) != nil)
            #expect(FileManager.default.fileExists(atPath: previousFile.path))
            readable.fulfill()
        }
        let published = TestExpectation(description: "new file is published")
        let images = fixture.repository.storedImageChanged
        let observation = Task {
            for await file in images where file != nil && file != fixture.previousFile {
                published.fulfill()
                break
            }
        }
        defer { observation.cancel() }

        try await fixture.repository.replace(imageData: data, crop: fullCrop())
        await fulfillment(of: [readable, published], timeout: 2)

        let file = try #require(fixture.repository.storedImageFileURL())
        #expect(try (ImageDecoder.validate(Data(contentsOf: file))) == file.pathExtension)
        #expect(["heic", "jpg"].contains(file.pathExtension))
        #expect(file != fixture.previousFile)
        #expect(!FileManager.default.fileExists(atPath: fixture.previousFile.path))
        #expect(fixture.userInfo.currentThemeUrl == nil)
        let urls = await fixture.api.urls
        #expect(urls.isEmpty, "사진첩 저장은 네트워크를 쓰지 않는다")
    }

    @Test func localPhotoStoredExtensionMatchesEncodedBytes() async throws {
        let fixtureFile = try #require(
            Bundle(for: Self.self).url(forResource: "theme-pattern", withExtension: "heic")
        )
        let data = try Data(contentsOf: fixtureFile)
        let fixture = try Fixture(responses: [])
        defer { fixture.cleanup() }

        try await fixture.repository.replace(imageData: data, crop: fullCrop())

        let file = try #require(fixture.repository.storedImageFileURL())
        #expect(["heic", "jpg"].contains(file.pathExtension))
        let stored = try Data(contentsOf: file)
        #expect(ImageDecoder.validate(stored) == file.pathExtension)
        let source = try #require(CGImageSourceCreateWithData(stored as CFData, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        let screen = screenPixelSize
        let scale = min(1, min(320 / screen.width, 160 / screen.height))
        #expect(abs(Double(image.width) - Double(floor(screen.width * scale))) <= 1)
        #expect(abs(Double(image.height) - Double(floor(screen.height * scale))) <= 1)
    }

    @Test func localPhotoStoresReducedPixelsAndBytes() async throws {
        let screen = screenPixelSize
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let size = CGSize(width: screen.width * 2, height: screen.height * 2)
        let data = UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 1) { context in
            for x in 0..<Int(size.width) {
                UIColor(hue: CGFloat((x * 137) % 360) / 360, saturation: 1, brightness: 1, alpha: 1).setFill()
                context.fill(CGRect(x: CGFloat(x), y: 0, width: 1, height: size.height))
            }
        }
        let fixture = try Fixture(responses: [])
        defer { fixture.cleanup() }

        let crop = try #require(PhotoThemeCrop(CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8)))
        try await fixture.repository.replace(imageData: data, crop: crop)

        let file = try #require(fixture.repository.storedImageFileURL())
        let stored = try Data(contentsOf: file)
        let source = try #require(CGImageSourceCreateWithData(stored as CFData, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(image.width == Int(screen.width))
        #expect(image.height == Int(screen.height))
        #expect(stored.count < data.count)
        #expect(["heic", "jpg"].contains(file.pathExtension))
        #expect(ImageDecoder.validate(stored) == file.pathExtension)
    }

    @Test func unsupportedBytesNeverReplacePreviousImage() async throws {
        let fixture = try Fixture(responses: [])
        defer { fixture.cleanup() }

        do {
            try await fixture.repository.replace(imageData: Data("invalid".utf8), crop: fullCrop())
            Issue.record("Unsupported bytes must not be stored")
        } catch {
            #expect(error as? PhotoThemeError == .unsupportedFormat)
        }
        try assertPreviousImage(fixture)
    }

    @Test func unrenderableCropKeepsPreviousBytesAndSelection() async throws {
        let fixture = try Fixture(responses: [])
        defer { fixture.cleanup() }
        let unbounded = try #require(PhotoThemeCrop(CGRect(x: 0, y: 0, width: CGFloat.greatestFiniteMagnitude,
                                                           height: CGFloat.greatestFiniteMagnitude)))
        do {
            try await fixture.repository.replace(imageData: imageData(color: .blue), crop: unbounded)
            Issue.record("An unrenderable crop must not replace the stored image")
        } catch {
            #expect(error as? PhotoThemeError == .invalidCrop)
        }
        try assertPreviousImage(fixture)
    }

    @Test func localPhotoFileStorageFailureKeepsPreviousBytesAndSelection() async throws {
        let fixture = try Fixture(responses: [])
        defer { fixture.cleanup() }
        fixture.fileManager.failsDirectoryLookup = true

        do {
            try await fixture.repository.replace(imageData: imageData(color: .blue), crop: fullCrop())
            Issue.record("A failed file write must not replace the stored image")
        } catch {}
        try assertPreviousImage(fixture)
    }

    @Test func localThemeIsNotRecoveredAfterFileLoss() async throws {
        let request = TestExpectation(description: "local theme must not trigger a download", isInverted: true)
        let fixture = try Fixture(responses: [], requestReceived: request)
        defer { fixture.cleanup() }
        try await fixture.repository.replace(imageData: imageData(color: .blue), crop: fullCrop())
        try FileManager.default.removeItem(at: #require(fixture.repository.storedImageFileURL()))

        let empty = TestExpectation(description: "missing local file")
        let useCase = DefaultObserveThemeUseCase(
            themeImageRepository: fixture.repository,
            onRestoreFailed: { Issue.record("recovery must not be attempted: \($0)") }
        )
        let images = useCase.execute()
        let observation = Task {
            for await file in images {
                #expect(file == nil)
                empty.fulfill()
            }
        }
        defer { observation.cancel() }
        await fulfillment(of: [empty, request], timeout: 0.1)
        let urls = await fixture.api.urls
        #expect(urls.isEmpty)
    }

    @Test func localSaveThenRemoteSaveRestoresRecovery() async throws {
        let remoteData = imageData(color: .green)
        let fixture = try Fixture(responses: [.success(remoteData)])
        defer { fixture.cleanup() }

        try await fixture.repository.replace(imageData: imageData(color: .blue), crop: fullCrop())
        #expect(fixture.repository.lastSelectedRawUrl == nil)

        try await fixture.repository.replace(rawUrl: rawURL)

        #expect(fixture.repository.lastSelectedRawUrl == rawURL)
        #expect(fixture.userInfo.currentThemeUrl == rawURL)
        let file = try #require(fixture.repository.storedImageFileURL())
        #expect(try (Data(contentsOf: file)) == remoteData)
    }

    private func assertPreviousImage(_ fixture: Fixture, sourceLocation: SourceLocation = #_sourceLocation) throws {
        #expect(fixture.userInfo.currentThemeImageFileName == "previous.png", sourceLocation: sourceLocation)
        #expect(fixture.userInfo.currentThemeUrl == "https://images.example.test/previous?ixid=test", sourceLocation: sourceLocation)
        #expect(try (Data(contentsOf: fixture.previousFile)) == fixture.previousData, sourceLocation: sourceLocation)
    }

    private func imageData(color: UIColor) -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).pngData { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
    }

    @MainActor
    private final class Fixture {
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
}
