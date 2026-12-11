@testable import Danogotchi
import Foundation
import Testing
import UIKit

@MainActor
final class PhotoCropScrollViewTests {
    @Test func initialCenterCropZoomAndMovementMatchImageCoordinates() throws {
        let view = try makeView()
        try assertCrop(#require(view.cropRect), CGRect(x: 0.375, y: 0, width: 0.25, height: 1))
        #expect(abs(view.minimumZoomScale - 0.0625) <= 0.0001)
        #expect(abs(view.maximumZoomScale - 4) <= 0.0001)
        #expect(view.backgroundColor == .black)
        #expect(!view.bounces)
        #expect(!view.bouncesZoom)

        view.setZoomScale(2, animated: false)
        view.setContentOffset(CGPoint(x: 400, y: 160), animated: false)
        try assertCrop(#require(view.cropRect), CGRect(x: 0.625, y: 0.5, width: 0.125, height: 0.5))
    }

    @Test func sameImageAndLayoutPreserveSelectionButNewImageResetsIt() throws {
        let view = try makeView()
        let image = try fixtureImage()
        view.setImage(image)
        view.layoutIfNeeded()
        view.accessibilityIncrement()
        #expect(view.accessibilityScroll(.up))
        #expect(view.accessibilityScroll(.left))
        let crop = try #require(view.cropRect)
        view.setImage(image)
        view.setNeedsLayout()
        view.layoutIfNeeded()
        try assertCrop(#require(view.cropRect), crop)

        view.frame.size = CGSize(width: 160, height: 320)
        view.setNeedsLayout()
        view.layoutIfNeeded()
        try assertCrop(#require(view.cropRect), crop)

        try view.setImage(fixtureImage())
        view.layoutIfNeeded()
        try assertCrop(#require(view.cropRect), CGRect(x: 0.375, y: 0, width: 0.25, height: 1))
    }

    @Test func initialImageCanMoveInEveryDirectionWithoutSnappingBack() throws {
        let view = try makeView()
        let initial = try #require(view.cropRect)
        for offset in [CGPoint(x: 80, y: 0), CGPoint(x: 160, y: 0),
                       CGPoint(x: 120, y: -40), CGPoint(x: 120, y: 40)] {
            view.setContentOffset(offset, animated: false)
            let moved = try #require(view.cropRect)
            #expect(moved != initial)
            view.setNeedsLayout()
            view.layoutIfNeeded()
            try assertCrop(#require(view.cropRect), moved)
            #expect(view.zoomScale == 1)
        }
    }

    @Test func accessibilityZoomAndMovementUseFullCanvasRange() throws {
        let view = try makeView()
        for _ in 0..<20 { view.accessibilityIncrement() }
        #expect(abs(view.zoomScale - view.maximumZoomScale) <= 0.0001)
        for _ in 0..<30 { view.accessibilityDecrement() }
        #expect(abs(view.zoomScale - view.minimumZoomScale) <= 0.0001)
        // 최소 배율에선 contentOffset 1픽셀(1/3pt)이 이미지 폭의 1/60이라 원점만 느슨하게 본다
        try assertCrop(#require(view.cropRect), CGRect(x: -1.5, y: -7.5, width: 4, height: 16),
                       originAccuracy: 0.1)
        for direction in [UIAccessibilityScrollDirection.left, .right, .up, .down] {
            let before = try #require(view.cropRect)
            #expect(view.accessibilityScroll(direction))
            #expect(view.cropRect != before)
            for _ in 0..<200 { #expect(view.accessibilityScroll(direction)) }
            let crop = try #require(view.cropRect)
            switch direction {
            case .left: #expect(abs(crop.maxX - 0) <= 0.0001)
            case .right: #expect(abs(crop.minX - 1) <= 0.0001)
            case .up: #expect(abs(crop.maxY - 0) <= 0.0001)
            case .down: #expect(abs(crop.minY - 1) <= 0.0001)
            default: Issue.record("Unexpected direction")
            }
        }
    }

    @Test func resizingPreservesSelectionCenterAndZoomRelativeToFill() throws {
        let view = try makeView()
        view.accessibilityIncrement()
        view.setContentOffset(CGPoint(x: 40, y: -40), animated: false)
        let before = try #require(view.cropRect)
        view.frame.size = CGSize(width: 160, height: 80)
        view.setNeedsLayout()
        view.layoutIfNeeded()
        let after = try #require(view.cropRect)
        #expect(abs(after.midX - before.midX) <= 0.0001)
        #expect(abs(after.midY - before.midY) <= 0.0001)
        #expect(abs(view.zoomScale - (0.5 * 1.25)) <= 0.0001)
    }

    @Test func disabledEditingAlsoBlocksAccessibilityActions() throws {
        let view = try makeView()
        let before = try #require(view.cropRect)
        view.isUserInteractionEnabled = false
        view.accessibilityIncrement()
        view.accessibilityDecrement()
        #expect(!view.accessibilityScroll(.up))
        #expect(!view.isScrollEnabled)
        try assertCrop(#require(view.cropRect), before)
        view.isUserInteractionEnabled = true
        #expect(view.isScrollEnabled)
        #expect(view.accessibilityScroll(.up))
        #expect(view.cropRect != before)
    }

    @Test func selectedPreviewRegionIsTheRegionEncodedForStorage() throws {
        let view = try makeView()
        view.setZoomScale(2, animated: false)
        view.setContentOffset(CGPoint(x: 400, y: 160), animated: false)
        let cropRect = try #require(view.cropRect)
        let result = try ThemeImageRenderer.render(data: Data(contentsOf: themeFixtureURL("heic")),
                                                   crop: #require(PhotoThemeCrop(cropRect)),
                                                   targetPixelSize: CGSize(width: 80, height: 160))
        let image = try #require(UIImage(data: result.data)?.cgImage)
        #expect(image.width == 40)
        #expect(image.height == 80)
        let pixel = try rgbaPixels(of: image)
        #expect(pixel.prefix(3).map { $0 > 128 } == [true, true, false])
    }

    @Test func smallMovedPreviewMatchesSavedPatternAndBlackMargins() throws {
        let view = try makeView()
        view.setZoomScale(0.125, animated: false)
        view.setContentOffset(CGPoint(x: -10, y: -40), animated: false)
        let crop = try #require(view.cropRect)
        assertCrop(crop, CGRect(x: -0.25, y: -2, width: 2, height: 8))
        let result = try ThemeImageRenderer.render(data: Data(contentsOf: themeFixtureURL("heic")),
                                                   crop: #require(PhotoThemeCrop(crop)),
                                                   targetPixelSize: CGSize(width: 80, height: 160))
        let saved = try #require(UIImage(data: result.data)?.cgImage)
        #expect(saved.width == 80)
        #expect(saved.height == 160)

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        // CALayer.render(in:)은 레이어 bounds 원점(contentOffset)을 적용하지 않는다
        let preview = try #require(UIGraphicsImageRenderer(size: view.bounds.size, format: format).image { context in
            context.cgContext.translateBy(x: -view.contentOffset.x, y: -view.contentOffset.y)
            view.layer.render(in: context.cgContext)
        }.cgImage)
        let points = [CGPoint(x: 20, y: 45), CGPoint(x: 40, y: 45),
                      CGPoint(x: 20, y: 55), CGPoint(x: 40, y: 55),
                      CGPoint(x: 5, y: 50), CGPoint(x: 60, y: 50),
                      CGPoint(x: 30, y: 20), CGPoint(x: 30, y: 100)]
        for point in points {
            var colors: [[UInt8]] = []
            for image in [preview, saved] {
                let pixelImage = try #require(image.cropping(to: CGRect(origin: point, size: CGSize(width: 1, height: 1))))
                try colors.append(rgbaPixels(of: pixelImage))
            }
            for channel in 0..<4 {
                #expect(abs(Double(colors[0][channel]) - Double(colors[1][channel])) <= 20, "\(point)")
            }
        }
    }

    private func makeView() throws -> PhotoCropScrollView {
        let view = PhotoCropScrollView(frame: CGRect(x: 0, y: 0, width: 80, height: 160))
        try view.setImage(fixtureImage())
        view.layoutIfNeeded()
        return view
    }

    private func fixtureImage() throws -> UIImage {
        try #require(ImageDecoder.decode(fileURL: themeFixtureURL("heic"), maxPixelSize: 320))
    }

    private func assertCrop(_ actual: CGRect, _ expected: CGRect, originAccuracy: CGFloat = 0.0001,
                            sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(abs(actual.minX - expected.minX) <= originAccuracy, sourceLocation: sourceLocation)
        #expect(abs(actual.minY - expected.minY) <= originAccuracy, sourceLocation: sourceLocation)
        #expect(abs(actual.width - expected.width) <= 0.0001, sourceLocation: sourceLocation)
        #expect(abs(actual.height - expected.height) <= 0.0001, sourceLocation: sourceLocation)
    }
}
