import ComposableArchitecture
@testable import Danogotchi
import Testing
import UIKit

@Suite(.tags(.integration))
@MainActor
final class RemoteImageLoaderTests {
    private struct Fixture {
        let loader: RemoteImageLoader
        let url: URL
        let calls: LockIsolated<Int>
        let cleanup: () -> Void
    }

    private func makeFixture(
        status: Int, body: Data,
        makeLoader: (URLSession) -> RemoteImageLoader = { RemoteImageLoader(session: $0) }
    ) throws -> Fixture {
        let host = UUID().uuidString.lowercased() + ".example.test"
        let url = try #require(URL(string: "https://\(host)/image.png"))
        let calls = LockIsolated(0)
        StubURLProtocol.register(host: host) { _ in
            calls.withValue { $0 += 1 }
            return (status, body)
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        return Fixture(loader: makeLoader(session), url: url, calls: calls) {
            session.invalidateAndCancel()
            StubURLProtocol.remove(host: host)
        }
    }

    /// scale 1로 그려야 2×2 픽셀이다
    private func pngData() -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2), format: format).pngData { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
    }

    @Test func successfulLoadReturnsImageAndServesSecondRequestFromCache() async throws {
        let fixture = try makeFixture(status: 200, body: pngData())
        defer { fixture.cleanup() }
        #expect(fixture.loader.cachedImage(for: fixture.url) == nil)

        let first = await fixture.loader.load(url: fixture.url)
        #expect(first?.width == 2)
        #expect(first?.height == 2)
        #expect(fixture.loader.cachedImage(for: fixture.url) != nil)

        let second = await fixture.loader.load(url: fixture.url)
        #expect(second === first)
        #expect(fixture.calls.value == 1)
    }

    @Test func decodingRunsOffMainWhenLoadedFromMain() async throws {
        let ranOnMain = LockIsolated<Bool?>(nil)
        let fixture = try makeFixture(status: 200, body: pngData()) { session in
            RemoteImageLoader(session: session) { data in
                ranOnMain.setValue(pthread_main_np() != 0)
                return ImageDecoder.decode(data: data, maxPixelSize: nil)
            }
        }
        defer { fixture.cleanup() }

        #expect(await fixture.loader.load(url: fixture.url) != nil)

        #expect(ranOnMain.value == false)
    }

    @Test func loadedImageKeepsOrientationFullSizeAndColorSpace() async throws {
        let pattern = try #require(ImageDecoder.decode(fileURL: themeFixtureURL("heic"), maxPixelSize: 320))
        let displayP3 = try #require(CGColorSpace(name: CGColorSpace.displayP3))
        let source = try #require(pattern.copy(colorSpace: displayP3))
        let fixture = try makeFixture(status: 200, body: jpegData(source, orientation: 6))
        defer { fixture.cleanup() }

        let image = try #require(await fixture.loader.load(url: fixture.url))

        // 320×160 원본이 방향 6으로 세워진다
        #expect(image.width == 160)
        #expect(image.height == 320)
        #expect(image.colorSpace?.name == CGColorSpace.displayP3)
        let topLeft = try #require(image.cropping(to: CGRect(x: 0, y: 0, width: 80, height: 160)))
        #expect(try averageColor(topLeft) == [false, false, true])
    }

    @Test func httpFailureReturnsNilAndIsNotCached() async throws {
        let fixture = try makeFixture(status: 404, body: pngData())
        defer { fixture.cleanup() }

        let image = await fixture.loader.load(url: fixture.url)

        #expect(image == nil)
        #expect(fixture.loader.cachedImage(for: fixture.url) == nil)
        _ = await fixture.loader.load(url: fixture.url)
        #expect(fixture.calls.value == 2)
    }

    @Test func nonImageBodyReturnsNil() async throws {
        let fixture = try makeFixture(status: 200, body: Data("not an image".utf8))
        defer { fixture.cleanup() }

        let image = await fixture.loader.load(url: fixture.url)

        #expect(image == nil)
        #expect(fixture.loader.cachedImage(for: fixture.url) == nil)
    }
}
