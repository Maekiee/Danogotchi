import CoreGraphics
import Foundation

final class RemoteImageLoader {
    private let cache = NSCache<NSURL, CGImage>()
    private let session: URLSession
    private let decode: @Sendable (Data) -> CGImage?

    init(
        session: URLSession = .shared,
        decode: @escaping @Sendable (Data) -> CGImage? = { ImageDecoder.decode(data: $0) }
    ) {
        self.session = session
        self.decode = decode
    }

    /// 메모리에 있는 이미지 즉시 반환, 셀 재사용 시 깜빡임 방지
    func cachedImage(for url: URL) -> CGImage? {
        cache.object(forKey: url as NSURL)
    }

    func load(url: URL) async -> CGImage? {
        if let cached = cachedImage(for: url) { return cached }

        guard let (data, response) = try? await session.data(from: url),
              let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let image = await Self.decode(data, using: decode) else { return nil }

        cache.setObject(image, forKey: url as NSURL)
        return image
    }

    /// 메인 스레드 밖에서 디코드
    @concurrent private static func decode(_ data: Data, using decode: @Sendable (Data) -> CGImage?) async -> CGImage? {
        decode(data)
    }
}
