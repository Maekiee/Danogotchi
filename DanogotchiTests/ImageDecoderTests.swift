@testable import Danogotchi
import Foundation
import ImageIO
import Testing
import UIKit

final class ImageDecoderTests {
    @Test func heicIsValidatedAndDownsampledToPixelLimit() throws {
        try assertFixtureDecodes(fileExtension: "heic")
    }

    @Test func webpIsValidatedAndDownsampledToPixelLimit() throws {
        try assertFixtureDecodes(fileExtension: "webp")
    }

    @Test func imageSmallerThanPixelLimitIsNotUpscaled() throws {
        let image = try #require(ImageDecoder.decode(fileURL: themeFixtureURL("webp"), maxPixelSize: 640)?.cgImage)
        #expect(image.width == 320)
        #expect(image.height == 160)
        try assertPatternPixels(image)
    }

    @Test func decodingUsesActualBytesDespiteWrongFileExtension() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".jpg")
        defer { try? FileManager.default.removeItem(at: file) }
        let data = try Data(contentsOf: themeFixtureURL("heic"))
        try data.write(to: file)
        #expect(ImageDecoder.validate(data) == "heic")
        let image = try #require(ImageDecoder.decode(fileURL: file, maxPixelSize: 80)?.cgImage)
        #expect(image.width == 80)
        #expect(image.height == 40)
        try assertPatternPixels(image)
    }

    @Test func truncatedImagePayloadsAreRejected() throws {
        for fileExtension in ["heic", "webp"] {
            let data = try Data(contentsOf: themeFixtureURL(fileExtension))
            #expect(ImageDecoder.validate(Data(data.prefix(32))) == nil, Comment(rawValue: fileExtension))
        }
    }

    @Test func missingOrInvalidFileCannotBeDecoded() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".heic")
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(ImageDecoder.decode(fileURL: file, maxPixelSize: 80) == nil)
        try Data("invalid image".utf8).write(to: file)
        #expect(ImageDecoder.decode(fileURL: file, maxPixelSize: 80) == nil)
    }

    @Test func dataOverloadDownsamplesTheSameBytesWithoutAFile() throws {
        for fileExtension in ["heic", "webp"] {
            let data = try Data(contentsOf: themeFixtureURL(fileExtension))
            let image = try #require(ImageDecoder.decode(data: data, maxPixelSize: 80)?.cgImage, Comment(rawValue: fileExtension))
            #expect(image.width == 80, Comment(rawValue: fileExtension))
            #expect(image.height == 40, Comment(rawValue: fileExtension))
            try assertPatternPixels(image)
        }
        #expect(ImageDecoder.decode(data: Data("invalid image".utf8), maxPixelSize: 80) == nil)
        #expect(ImageDecoder.decode(data: Data(), maxPixelSize: 80) == nil)
    }

    private func assertFixtureDecodes(fileExtension: String) throws {
        let file = try themeFixtureURL(fileExtension)
        let data = try Data(contentsOf: file)
        #expect(ImageDecoder.validate(data) == fileExtension)
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == 320)
        #expect(properties[kCGImagePropertyPixelHeight] as? Int == 160)

        let image = try #require(ImageDecoder.decode(fileURL: file, maxPixelSize: 80)?.cgImage)
        #expect(image.width == 80)
        #expect(image.height == 40)
        try assertPatternPixels(image)
        #expect(try (Data(contentsOf: file)) == data, "Downsampling must not rewrite the stored image")
    }
}
