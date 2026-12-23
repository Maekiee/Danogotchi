@testable import Danogotchi
import ImageIO
import Testing
import UIKit

@Suite(.tags(.integration))
@MainActor
final class LocalPhotoPersistenceTests {
    private let rawURL = "https://images.example.test/photo?ixid=test"

    private func fullCrop() throws -> PhotoThemeCrop {
        try #require(PhotoThemeCrop(CGRect(x: 0, y: 0, width: 1, height: 1)))
    }

    @Test func localPhotoReplacesBytesClearsRawUrlAndRemovesPreviousImage() async throws {
        let data = imageData(color: .blue)
        let fixture = try ThemeImageFixture(responses: [])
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
        let fixture = try ThemeImageFixture(responses: [])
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
        let fixture = try ThemeImageFixture(responses: [])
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
        let fixture = try ThemeImageFixture(responses: [])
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
        let fixture = try ThemeImageFixture(responses: [])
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
        let fixture = try ThemeImageFixture(responses: [])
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
        let fixture = try ThemeImageFixture(responses: [], requestReceived: request)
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
        let fixture = try ThemeImageFixture(responses: [.success(remoteData)])
        defer { fixture.cleanup() }

        try await fixture.repository.replace(imageData: imageData(color: .blue), crop: fullCrop())
        #expect(fixture.repository.lastSelectedRawUrl == nil)

        try await fixture.repository.replace(rawUrl: rawURL)

        #expect(fixture.repository.lastSelectedRawUrl == rawURL)
        #expect(fixture.userInfo.currentThemeUrl == rawURL)
        let file = try #require(fixture.repository.storedImageFileURL())
        #expect(try (Data(contentsOf: file)) == remoteData)
    }
}
