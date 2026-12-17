import ComposableArchitecture
@testable import Danogotchi
import ImageIO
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
        decode: @escaping @Sendable (Data) -> CGImage? = { ImageDecoder.decode(data: $0) }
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
        return Fixture(loader: RemoteImageLoader(session: session, decode: decode), url: url, calls: calls) {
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
        let fixture = try makeFixture(status: 200, body: pngData()) { data in
            ranOnMain.setValue(pthread_main_np() != 0)
            return ImageDecoder.decode(data: data)
        }
        defer { fixture.cleanup() }

        #expect(await fixture.loader.load(url: fixture.url) != nil)

        #expect(ranOnMain.value == false)
    }

    @Test func loadedImageKeepsOrientationFullSizeAndColorSpace() async throws {
        let pattern = try #require(ImageDecoder.decode(fileURL: themeFixtureURL("heic"), maxPixelSize: 320))
        let displayP3 = try #require(CGColorSpace(name: CGColorSpace.displayP3))
        let source = try #require(pattern.copy(colorSpace: displayP3))
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, source, [kCGImagePropertyOrientation: 6] as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        let fixture = try makeFixture(status: 200, body: data as Data)
        defer { fixture.cleanup() }

        let image = try #require(await fixture.loader.load(url: fixture.url))

        // 320×160 원본이 방향 6으로 세워진다
        #expect(image.width == 160)
        #expect(image.height == 320)
        #expect(image.colorSpace?.name == CGColorSpace.displayP3)
        try assertPixel(image, x: 0.75, y: 0.25, rgb: rgb(of: source, x: 0.25, y: 0.25))
        try assertPixel(image, x: 0.25, y: 0.25, rgb: rgb(of: source, x: 0.25, y: 0.75))
    }

    private func rgb(of image: CGImage, x: CGFloat, y: CGFloat) throws -> [Double] {
        let point = CGRect(x: CGFloat(image.width) * x, y: CGFloat(image.height) * y, width: 1, height: 1)
        return try rgbaPixels(of: #require(image.cropping(to: point))).prefix(3).map(Double.init)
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
