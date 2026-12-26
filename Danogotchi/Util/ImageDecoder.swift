import Foundation
import ImageIO
import UniformTypeIdentifiers

/// ImageIO 기반 이미지 디코딩, 파일 내용으로 포맷 판별
public enum ImageDecoder {
    public static func decode(fileURL: URL, maxPixelSize: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(fileURL as CFURL, nil) else { return nil }
        return makeThumbnail(from: source, maxPixelSize: maxPixelSize)
    }

    /// 메모리의 이미지 바이트를 바로 다운샘플, maxPixelSize가 nil이면 원본 크기
    public static func decode(data: Data, maxPixelSize: Int?) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return makeThumbnail(from: source, maxPixelSize: maxPixelSize)
    }

    public static func validate(_ data: Data) -> String? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let uti = CGImageSourceGetType(source),
              let fileExtension = UTType(uti as String)?.preferredFilenameExtension,
              makeThumbnail(from: source, maxPixelSize: 64) != nil else { return nil }

        return fileExtension
    }

    /// 화면 표시·저장용 합성 공용 다운샘플
    public static func makeThumbnail(from source: CGImageSource, maxPixelSize: Int?) -> CGImage? {
        var options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true
        ]
        options[kCGImageSourceThumbnailMaxPixelSize] = maxPixelSize
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
