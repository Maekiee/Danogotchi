import CoreGraphics
import Foundation

public final class RemoteImageLoader {
    private let cache = NSCache<NSURL, CGImage>()
    private let session: URLSession
    private let decode: @concurrent @Sendable (Data) async -> CGImage?

    public init(
        session: URLSession = .shared,
        decode: @escaping @concurrent @Sendable (Data) async -> CGImage? = { ImageDecoder.decode(data: $0, maxPixelSize: nil) }
    ) {
        self.session = session
        self.decode = decode
    }

    /// 메모리에 있는 이미지 즉시 반환, 셀 재사용 시 깜빡임 방지
    public func cachedImage(for url: URL) -> CGImage? {
        cache.object(forKey: url as NSURL)
    }

    public func load(url: URL) async -> CGImage? {
        if let cached = cachedImage(for: url) { return cached }

        guard let (data, response) = try? await session.data(from: url),
              let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let image = await decode(data) else { return nil }

        cache.setObject(image, forKey: url as NSURL)
        return image
    }
}
