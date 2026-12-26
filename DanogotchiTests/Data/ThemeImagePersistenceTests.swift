import ConcurrencyExtras
@testable import Danogotchi
@testable import Domain
@testable import DomainTesting
import Testing
import UIKit
@testable import Util

@Suite(.tags(.integration))
@MainActor
final class ThemeImagePersistenceTests {
    private let rawURL = "https://images.example.test/photo?ixid=test"

    @Test func successReplacesBytesPublishesFileAndRemovesPreviousImage() async throws {
        let data = imageData(color: .blue)
        let fixture = try ThemeImageFixture(responses: [.success(data)])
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
        let fixture = try ThemeImageFixture(responses: [.failure(URLError(.cannotDecodeContentData)), .success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        try await fixture.repository.replace(rawUrl: rawURL)
        let urls = await fixture.api.urls
        let queries = urls.compactMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems }
        #expect(queries.map { $0.first(where: { $0.name == "fm" })?.value } == ["heic", "webp"])
        #expect(queries.allSatisfy { $0.contains(URLQueryItem(name: "ixid", value: "test")) })
        #expect(fixture.repository.storedImageFileURL()?.pathExtension == "png")
    }

    @Test func invalidFirstImageAlsoFallsBack() async throws {
        let fixture = try ThemeImageFixture(responses: [.success(Data("invalid".utf8)), .success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        try await fixture.repository.replace(rawUrl: rawURL)
        let requests = await fixture.api.urls
        #expect(requests.count == 2)
    }

    @Test func downloadFailureKeepsPreviousBytesAndSelection() async throws {
        let fixture = try ThemeImageFixture(responses: [
            .failure(URLError(.notConnectedToInternet)),
            .failure(URLError(.notConnectedToInternet))
        ])
        defer { fixture.cleanup() }
        do {
            try await fixture.repository.replace(rawUrl: rawURL)
            Issue.record("A failed replacement must keep the previous image")
        } catch {}
        try assertPreviousImage(fixture)
    }

    @Test func invalidBytesNeverReplacePreviousImage() async throws {
        let fixture = try ThemeImageFixture(responses: [.success(Data()), .success(Data("invalid".utf8))])
        defer { fixture.cleanup() }
        do {
            try await fixture.repository.replace(rawUrl: rawURL)
            Issue.record("A failed replacement must keep the previous image")
        } catch {}
        try assertPreviousImage(fixture)
    }

    @Test func fileStorageFailureKeepsPreviousBytesAndSelection() async throws {
        let fixture = try ThemeImageFixture(responses: [.success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        fixture.fileManager.failsDirectoryLookup = true
        do {
            try await fixture.repository.replace(rawUrl: rawURL)
            Issue.record("A failed replacement must keep the previous image")
        } catch {}
        try assertPreviousImage(fixture)
    }

    @Test func requestUsesScreenPixelsCenterCropAndQuality() async throws {
        let fixture = try ThemeImageFixture(responses: [.success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        try await fixture.repository.replace(rawUrl: rawURL)
        let urls = await fixture.api.urls
        #expect(urls.count == 1)
        let url = try #require(urls.first)
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        let size = ThemeImageFixture.screenPixelSize
        let expected = ["w": String(Int(size.width)), "h": String(Int(size.height)),
                        "fit": "crop", "crop": "center", "fm": "heic", "q": "85", "ixid": "test"]
        for (name, value) in expected {
            #expect(items.filter { $0.name == name }.map(\.value) == [value], "\(name)")
        }
    }

    @Test func legacyQueryIsReplacedForBothFormatAttempts() async throws {
        let fixture = try ThemeImageFixture(responses: [.failure(URLError(.cannotDecodeContentData)), .success(imageData(color: .blue))])
        defer { fixture.cleanup() }
        let legacyURL = rawURL + "&fm=jpg&q=80&w=4000&h=3000&fit=max&crop=faces&fm=png"
        try await fixture.repository.replace(rawUrl: legacyURL)
        let urls = await fixture.api.urls
        #expect(urls.count == 2)
        let size = ThemeImageFixture.screenPixelSize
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
        let fixture = try ThemeImageFixture(responses: [.success(imageData(color: .blue))])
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
        let fixture = try ThemeImageFixture(responses: [.success(imageData(color: .blue))])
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
        let fixture = try ThemeImageFixture(responses: [], requestReceived: request)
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
        let fixture = try ThemeImageFixture(responses: [], requestReceived: request)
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
        let fixture = try ThemeImageFixture(responses: [.success(data)])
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
        let fixture = try ThemeImageFixture(responses: [.failure(URLError(.notConnectedToInternet)),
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
}
