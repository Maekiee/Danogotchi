import ImageIO
import Testing
import UIKit

/// 픽스처 번들을 찾기 위한 앵커
private final class TestBundleAnchor {}

/// 네 분면이 빨강·초록·파랑·노랑인 320×160 패턴 픽스처
func themeFixtureURL(_ fileExtension: String,
                     sourceLocation: SourceLocation = #_sourceLocation) throws -> URL {
    try #require(Bundle(for: TestBundleAnchor.self).url(forResource: "theme-pattern", withExtension: fileExtension),
                 sourceLocation: sourceLocation)
}

func storedImage(_ data: Data, sourceLocation: SourceLocation = #_sourceLocation) throws -> CGImage {
    let source = try #require(CGImageSourceCreateWithData(data as CFData, nil), sourceLocation: sourceLocation)
    return try #require(CGImageSourceCreateImageAtIndex(source, 0, nil), sourceLocation: sourceLocation)
}

/// EXIF 방향을 적은 JPEG로 인코딩한다
func jpegData(_ image: CGImage, orientation: Int, sourceLocation: SourceLocation = #_sourceLocation) throws -> Data {
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil),
                                   sourceLocation: sourceLocation)
    CGImageDestinationAddImage(destination, image, [kCGImagePropertyOrientation: orientation] as CFDictionary)
    #expect(CGImageDestinationFinalize(destination), sourceLocation: sourceLocation)
    return data as Data
}

/// CGImage를 RGBA 바이트로 읽는다 — 1×1로 그리면 그 영역의 평균색이다
func rgbaPixels(of image: CGImage, width: Int = 1, height: Int = 1,
                sourceLocation: SourceLocation = #_sourceLocation) throws -> [UInt8] {
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    try pixels.withUnsafeMutableBytes { buffer in
        let context = try #require(CGContext(
            data: buffer.baseAddress, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        ), sourceLocation: sourceLocation)
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    }
    return pixels
}

func averageColor(_ image: CGImage) throws -> [Bool] {
    try rgbaPixels(of: image).prefix(3).map { $0 > 128 }
}

/// 정규화 좌표 한 점의 색을 확인한다
func assertPixel(_ image: CGImage, x: CGFloat, y: CGFloat, rgb: [Double],
                 sourceLocation: SourceLocation = #_sourceLocation) throws {
    let sample = try #require(image.cropping(to: CGRect(x: floor(CGFloat(image.width) * x),
                                                        y: floor(CGFloat(image.height) * y), width: 1, height: 1)),
                              sourceLocation: sourceLocation)
    let pixel = try rgbaPixels(of: sample, sourceLocation: sourceLocation)
    for channel in 0..<3 {
        #expect(abs(Double(pixel[channel]) - rgb[channel]) <= 20, sourceLocation: sourceLocation)
    }
    #expect(pixel[3] == 255, sourceLocation: sourceLocation)
}

/// 크기뿐 아니라 실제로 그린 색상도 확인해 검은 이미지가 성공으로 처리되지 않게 한다.
func assertPatternPixels(_ image: CGImage, sourceLocation: SourceLocation = #_sourceLocation) throws {
    let width = image.width
    let height = image.height
    let pixels = try rgbaPixels(of: image, width: width, height: height, sourceLocation: sourceLocation)

    var colors = Set<[Bool]>()
    for y in [height / 4, height * 3 / 4] {
        for x in [width / 4, width * 3 / 4] {
            let offset = (y * width + x) * 4
            colors.insert((0..<3).map { pixels[offset + $0] > 128 })
            #expect(pixels[offset + 3] == 255, sourceLocation: sourceLocation)
        }
    }
    #expect(colors == Set([[true, false, false], [false, true, false],
                           [false, false, true], [true, true, false]]), sourceLocation: sourceLocation)
}
