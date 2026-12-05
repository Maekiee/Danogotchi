import ImageIO
import UniformTypeIdentifiers
import UIKit

/// ImageIO 기반 이미지 디코딩, 파일 내용으로 포맷 판별
enum ImageDecoder {
    static func decode(fileURL: URL, maxPixelSize: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(fileURL as CFURL, nil),
              let cgImage = makeThumbnail(from: source, maxPixelSize: maxPixelSize) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    /// 메모리의 이미지 바이트를 바로 다운샘플
    static func decode(data: Data, maxPixelSize: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let cgImage = makeThumbnail(from: source, maxPixelSize: maxPixelSize) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    static func validate(_ data: Data) -> String? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let uti = CGImageSourceGetType(source),
              let fileExtension = UTType(uti as String)?.preferredFilenameExtension else { return nil }

        guard makeThumbnail(from: source, maxPixelSize: 64) != nil else { return nil }

        return fileExtension
    }

    // 화면 표시·저장용 합성 공용 다운샘플
    static func makeThumbnail(from source: CGImageSource, maxPixelSize: Int) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
