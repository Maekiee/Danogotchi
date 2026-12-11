@testable import Danogotchi
import Foundation
import Testing
import UIKit

@Suite(.tags(.integration))
final class RemoteImageLoaderTests {
    private final class CallCounter: @unchecked Sendable {
        private let lock = NSLock()
        private var value = 0
        var count: Int { lock.withLock { value } }
        func increment() { lock.withLock { value += 1 } }
    }

    private struct Fixture {
        let loader: RemoteImageLoader
        let url: URL
        let calls: CallCounter
        let cleanup: () -> Void
    }

    private func makeFixture(status: Int, body: Data) throws -> Fixture {
        let host = UUID().uuidString.lowercased() + ".example.test"
        let url = try #require(URL(string: "https://\(host)/image.png"))
        let calls = CallCounter()
        StubURLProtocol.register(host: host) { _ in
            calls.increment()
            return (status, body)
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        return Fixture(loader: RemoteImageLoader(session: session), url: url, calls: calls) {
            session.invalidateAndCancel()
            StubURLProtocol.remove(host: host)
        }
    }

    /// scale 1로 그려야 UIImage(data:)가 돌려주는 크기가 2×2 포인트다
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
        #expect(first?.size == CGSize(width: 2, height: 2))
        #expect(fixture.loader.cachedImage(for: fixture.url) != nil)

        let second = await fixture.loader.load(url: fixture.url)
        #expect(second === first)
        #expect(fixture.calls.count == 1)
    }

    @Test func httpFailureReturnsNilAndIsNotCached() async throws {
        let fixture = try makeFixture(status: 404, body: pngData())
        defer { fixture.cleanup() }

        let image = await fixture.loader.load(url: fixture.url)

        #expect(image == nil)
        #expect(fixture.loader.cachedImage(for: fixture.url) == nil)
        _ = await fixture.loader.load(url: fixture.url)
        #expect(fixture.calls.count == 2)
    }

    @Test func nonImageBodyReturnsNil() async throws {
        let fixture = try makeFixture(status: 200, body: Data("not an image".utf8))
        defer { fixture.cleanup() }

        let image = await fixture.loader.load(url: fixture.url)

        #expect(image == nil)
        #expect(fixture.loader.cachedImage(for: fixture.url) == nil)
    }
}
