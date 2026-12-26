@testable import Danogotchi
@testable import Domain
import Testing
import UIKit
@testable import Util

final class ThemeImageRendererTests {
    private let fullCrop = CGRect(x: 0, y: 0, width: 1, height: 1)

    @Test func renderedImageHasDownsampledPixelsAndMatchingFormat() throws {
        let data = try Data(contentsOf: themeFixtureURL("heic"))
        let result = try render(data, crop: fullCrop, target: CGSize(width: 80, height: 40))
        #expect(["heic", "jpg"].contains(result.fileExtension))
        #expect(ImageDecoder.validate(result.data) == result.fileExtension)
        let image = try storedImage(result.data)
        #expect(image.width == 80)
        #expect(image.height == 40)
        try assertPatternPixels(image)
    }

    @Test func renderedImageDoesNotUpscaleSmallImages() throws {
        let data = try Data(contentsOf: themeFixtureURL("heic"))
        let result = try render(data, crop: fullCrop, target: CGSize(width: 640, height: 320))
        let image = try storedImage(result.data)
        #expect(image.width == 320)
        #expect(image.height == 160)
        try assertPatternPixels(image)
    }

    @Test func renderedImageAppliesOrientationWithoutRotatingTwice() throws {
        let image = try #require(ImageDecoder.decode(fileURL: themeFixtureURL("heic"), maxPixelSize: 320))
        let data = try jpegData(image, orientation: 6)

        let result = try render(data, crop: fullCrop, target: CGSize(width: 40, height: 80))
        let stored = try storedImage(result.data)
        #expect(stored.width == 40)
        #expect(stored.height == 80)
        let displayed = try #require(ImageDecoder.decode(data: result.data, maxPixelSize: 80))
        #expect(displayed.width == 40)
        #expect(displayed.height == 80)
        try assertPatternPixels(stored)
    }

    @Test func renderedImageCompositesTransparencyOnOpaqueBlack() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let data = UIGraphicsImageRenderer(size: CGSize(width: 160, height: 80), format: format).pngData { context in
            UIColor.red.withAlphaComponent(0.5).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 160, height: 80))
        }
        let result = try render(data, crop: CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5), target: CGSize(width: 80, height: 40))
        #expect(["heic", "jpg"].contains(result.fileExtension))
        #expect(ImageDecoder.validate(result.data) == result.fileExtension)
        let image = try storedImage(result.data)
        #expect(image.width == 80)
        #expect(image.height == 40)
        let pixel = try rgbaPixels(of: image)
        #expect(abs(Double(pixel[0]) - 128) <= 15)
        #expect(pixel[1] < 15)
        #expect(pixel[2] < 15)
        #expect(pixel[3] == 255)
    }

    @Test func renderedImageConvertsDisplayP3ToSRGB() throws {
        let space = try #require(CGColorSpace(name: CGColorSpace.displayP3))
        let context = try #require(CGContext(data: nil, width: 160, height: 80, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                             bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        try context.setFillColor(#require(CGColor(colorSpace: space, components: [0.5, 1, 0.5, 1])))
        context.fill(CGRect(x: 0, y: 0, width: 160, height: 80))
        let data = try jpegData(#require(context.makeImage()), orientation: 1)

        let image = try storedImage(render(data, crop: fullCrop, target: CGSize(width: 80, height: 40)).data)
        #expect(image.colorSpace?.name == CGColorSpace.sRGB)
        try assertPixel(image, x: 0.5, y: 0.5, rgb: [54, 255, 109])
    }

    @Test func renderedImageRejectsInvalidInput() {
        if let error = #expect(
            throws: (any Error).self,
            performing: { try render(Data("invalid".utf8), crop: fullCrop, target: CGSize(width: 80, height: 40)) }
        ) {
            #expect(error as? PhotoThemeError == .unsupportedFormat)
        }
    }

    @Test func selectedCropUsesOrientedCoordinatesForAllEXIFOrientations() throws {
        let image = try #require(ImageDecoder.decode(fileURL: themeFixtureURL("heic"), maxPixelSize: 320))
        let expectedColors = [[true, false, false], [false, true, false], [true, true, false], [false, false, true],
                              [true, false, false], [false, false, true], [true, true, false], [false, true, false]]
        for orientation in 1...8 {
            let data = try jpegData(image, orientation: orientation)
            let target = orientation >= 5 ? CGSize(width: 40, height: 80) : CGSize(width: 80, height: 40)
            for crop in [CGRect(x: 0, y: 0, width: 0.5, height: 0.5),
                         CGRect(x: -0.5, y: -0.5, width: 1, height: 1)] {
                let result = try render(data, crop: crop, target: target)
                let stored = try storedImage(result.data)
                #expect(stored.width == Int(target.width), "orientation: \(orientation)")
                #expect(stored.height == Int(target.height), "orientation: \(orientation)")
                if crop.minX < 0 {
                    try assertPixel(stored, x: 0.25, y: 0.25, rgb: [0, 0, 0])
                    let quadrant = try #require(stored.cropping(to: CGRect(
                        x: target.width * 0.625, y: target.height * 0.625,
                        width: target.width * 0.25, height: target.height * 0.25
                    )))
                    #expect(try (averageColor(quadrant)) == expectedColors[orientation - 1], "orientation: \(orientation)")
                } else {
                    #expect(try (averageColor(stored)) == expectedColors[orientation - 1], "orientation: \(orientation)")
                }
            }
        }
    }

    @Test func centerCropKeepsCenterPatternAndZoomedCropDoesNotUpscale() throws {
        let data = try Data(contentsOf: themeFixtureURL("heic"))
        let center = try render(data, crop: CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5), target: CGSize(width: 80, height: 40))
        try assertPatternPixels(storedImage(center.data))

        let zoomed = try render(data, crop: CGRect(x: 0.75, y: 0.5, width: 0.125, height: 0.5), target: CGSize(width: 200, height: 400))
        let image = try storedImage(zoomed.data)
        #expect(image.width == 40)
        #expect(image.height == 80)
        #expect(try (averageColor(image)) == [true, true, false])
    }

    @Test func zoomedOutCanvasPreservesAllFourBlackMarginsAndPatternPlacement() throws {
        let data = try Data(contentsOf: themeFixtureURL("heic"))
        let result = try render(data, crop: CGRect(x: -0.5, y: -0.5, width: 2, height: 2), target: CGSize(width: 160, height: 80))
        let image = try storedImage(result.data)
        #expect(image.width == 160)
        #expect(image.height == 80)
        for point in [CGPoint(x: 0.125, y: 0.5), CGPoint(x: 0.875, y: 0.5),
                      CGPoint(x: 0.5, y: 0.125), CGPoint(x: 0.5, y: 0.875)] {
            try assertPixel(image, x: point.x, y: point.y, rgb: [0, 0, 0])
        }
        try assertPixel(image, x: 0.375, y: 0.375, rgb: [240, 32, 32])
        try assertPixel(image, x: 0.625, y: 0.375, rgb: [32, 240, 32])
        try assertPixel(image, x: 0.375, y: 0.625, rgb: [32, 32, 240])
        try assertPixel(image, x: 0.625, y: 0.625, rgb: [240, 240, 32])
    }

    @Test func insufficientSourcePixelsShrinkEntireCanvasWithoutChangingPlacement() throws {
        let data = try Data(contentsOf: themeFixtureURL("heic"))
        let result = try render(data, crop: CGRect(x: -0.5, y: -0.5, width: 2, height: 2), target: CGSize(width: 1280, height: 640))
        let image = try storedImage(result.data)
        #expect(image.width == 640)
        #expect(image.height == 320)
        try assertPixel(image, x: 0.125, y: 0.5, rgb: [0, 0, 0])
        try assertPixel(image, x: 0.375, y: 0.375, rgb: [240, 32, 32])
        try assertPixel(image, x: 0.625, y: 0.625, rgb: [240, 240, 32])
    }

    @Test func photoOutsideCanvasIsClippedAndRemainingSpaceIsBlack() throws {
        let data = try Data(contentsOf: themeFixtureURL("heic"))
        let result = try render(data, crop: CGRect(x: 0.5, y: 0.5, width: 1, height: 1), target: CGSize(width: 160, height: 80))
        let image = try storedImage(result.data)
        try assertPixel(image, x: 0.25, y: 0.25, rgb: [240, 240, 32])
        try assertPixel(image, x: 0.75, y: 0.25, rgb: [0, 0, 0])
        try assertPixel(image, x: 0.25, y: 0.75, rgb: [0, 0, 0])
    }

    @Test func areaTooLargeToFormACanvasIsRejected() throws {
        let data = try Data(contentsOf: themeFixtureURL("heic"))
        let unbounded = CGRect(x: 0, y: 0, width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        if let error = #expect(
            throws: (any Error).self,
            performing: { try render(data, crop: unbounded, target: CGSize(width: 80, height: 40)) }
        ) {
            #expect(error as? PhotoThemeError == .invalidCrop)
        }
    }

    /// 저장할 수 없는 영역은 PhotoThemeCrop이 막으므로 테스트도 같은 문을 지난다
    private func render(_ data: Data, crop: CGRect, target: CGSize) throws -> (data: Data, fileExtension: String) {
        try ThemeImageRenderer.render(data: data, crop: #require(PhotoThemeCrop(crop)), targetPixelSize: target)
    }
}
