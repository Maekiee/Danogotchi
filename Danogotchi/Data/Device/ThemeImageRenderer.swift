import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// 선택 영역을 화면 규격 이미지로 합성, targetPixelSize와 같은 종횡비 필수
enum ThemeImageRenderer {
    private static let formats: [(type: UTType, fileExtension: String)] = [(.heic, "heic"), (.jpeg, "jpg")]
    private static let compressionQuality = 0.85

    static func render(
        data: Data,
        crop: PhotoThemeCrop,
        targetPixelSize: CGSize
    ) throws -> (data: Data, fileExtension: String) {
        guard targetPixelSize.width >= 1, targetPixelSize.height >= 1 else {
            throw PhotoThemeError.invalidCrop
        }
        let cropRect = crop.rect
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, options),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? NSNumber,
              let height = properties[kCGImagePropertyPixelHeight] as? NSNumber,
              width.doubleValue > 0, height.doubleValue > 0 else {
            throw PhotoThemeError.unsupportedFormat
        }

        var sourceSize = CGSize(width: width.doubleValue, height: height.doubleValue)
        let orientation = properties[kCGImagePropertyOrientation] as? Int ?? 1
        if (5...8).contains(orientation) {
            sourceSize = CGSize(width: sourceSize.height, height: sourceSize.width)
        }
        let selectedSize = CGSize(width: sourceSize.width * cropRect.width, height: sourceSize.height * cropRect.height)
        guard selectedSize.width.isFinite, selectedSize.height.isFinite else {
            throw PhotoThemeError.invalidCrop
        }
        let thumbnailScale = min(1, max(targetPixelSize.width / selectedSize.width, targetPixelSize.height / selectedSize.height))
        let maxPixelSize = Int(ceil(max(sourceSize.width, sourceSize.height) * thumbnailScale))
        guard let thumbnail = ImageDecoder.makeThumbnail(from: source, maxPixelSize: maxPixelSize) else {
            throw PhotoThemeError.unsupportedFormat
        }

        let outputScale = min(1, min(selectedSize.width / targetPixelSize.width, selectedSize.height / targetPixelSize.height))
        let outputSize = CGSize(width: max(1, floor(targetPixelSize.width * outputScale)),
                                height: max(1, floor(targetPixelSize.height * outputScale)))
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: Int(outputSize.width), height: Int(outputSize.height),
                                      bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace,
                                      bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.noneSkipFirst.rawValue) else {
            throw PhotoThemeError.encodingFailed
        }
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.fill(CGRect(origin: .zero, size: outputSize))
        // CGContext 원점은 왼쪽 아래, 자르기 영역의 아래쪽 끝을 기준으로 배치
        context.draw(thumbnail, in: CGRect(
            x: -cropRect.minX * outputSize.width / cropRect.width,
            y: (cropRect.maxY - 1) * outputSize.height / cropRect.height,
            width: outputSize.width / cropRect.width,
            height: outputSize.height / cropRect.height
        ))
        guard let image = context.makeImage() else { throw PhotoThemeError.encodingFailed }

        for (type, fileExtension) in formats {
            let output = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(output, type.identifier as CFString, 1, nil) else {
                continue
            }
            let encodingOptions: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: compressionQuality]
            CGImageDestinationAddImage(destination, image, encodingOptions as CFDictionary)
            if CGImageDestinationFinalize(destination) {
                return (output as Data, fileExtension)
            }
        }

        throw PhotoThemeError.encodingFailed
    }
}
