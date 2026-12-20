import CoreGraphics
@testable import Danogotchi
import Testing

/// 매니페스트(`weather.json`)와 시트 에셋이 어긋나면 화면에 빈 칸이 조용히 렌더된다.
@MainActor
final class WeatherSpriteTests {
    private func loadManifest() throws -> SpriteSheetManifest {
        try #require(SpriteSheetManifest.weather, "weather.json을 번들에서 읽지 못했다")
    }

    private func loadSheet(_ type: WeatherType) throws -> CGImage {
        try #require(SpriteSheetLoader.sheet(named: "weather-\(type.rawValue)"), "weather-\(type.rawValue) 로드 실패")
    }

    @Test("날씨 일곱 종류가 모두 시트 격자 안에 들어간다") func allSevenWeathersFitInSheetGrid() throws {
        let manifest = try loadManifest()

        for type in WeatherType.allCases {
            let sheet = try loadSheet(type)
            let size = CGSize(width: sheet.width, height: sheet.height)
            let clip = try #require(manifest.clip(named: type.rawValue), "\(type.rawValue)가 매니페스트에 없다")

            #expect(
                manifest.unitRects(of: clip, sheetPixelSize: size).count ==
                    clip.frameCount,
                "\(type.rawValue) 프레임 수 불일치"
            )
        }
    }

    @Test("유닛 사각형은 선언된 프레임 크기를 사용한다") func unitRectUsesDeclaredFrameSize() throws {
        let manifest = try loadManifest()
        let clip = SpriteSheetManifest.Clip(
            name: "test",
            row: 0,
            frameCount: 2,
            fps: 1,
            loop: false
        )
        let sheet = try loadSheet(.rain)
        let rects = manifest.unitRects(
            of: clip,
            sheetPixelSize: CGSize(width: sheet.width, height: sheet.height)
        )

        #expect(rects.count == clip.frameCount)
        #expect(Set(rects.map(\.minY)).count == 1)

        let width = CGFloat(manifest.frameWidth) / CGFloat(sheet.width)
        let height = CGFloat(manifest.frameHeight) / CGFloat(sheet.height)
        for (index, rect) in rects.enumerated() {
            #expect(abs(rect.width - width) <= .ulpOfOne)
            #expect(abs(rect.minX - (CGFloat(index) * width)) <= .ulpOfOne)
            #expect(abs(rect.height - height) <= .ulpOfOne)
            #expect(rect.minY == 0)
        }
        #expect(try abs((#require(rects.last).maxX) - (CGFloat(clip.frameCount) * width)) <= .ulpOfOne)
    }

    @Test("날씨마다 1200x800 프레임 4칸짜리 한 줄 시트로 빈틈없이 채워진다") func eachWeatherFillsOneRowOfFour1200x800Frames() throws {
        let manifest = try loadManifest()
        #expect(manifest.frameWidth == 1200)
        #expect(manifest.frameHeight == 800)

        for type in WeatherType.allCases {
            let sheet = try loadSheet(type)
            #expect(sheet.width == 4800, "\(type.rawValue)")
            #expect(sheet.height == 800, "\(type.rawValue)")
            let clip = try #require(manifest.clip(named: type.rawValue))
            #expect(clip.row == 0)
            #expect(clip.frameCount == 4)
            #expect(clip.fps == 4)
            #expect(clip.loop)
            let rects = manifest.unitRects(of: clip, sheetPixelSize: CGSize(width: sheet.width, height: sheet.height))
            #expect(rects.count == 4)
            for (column, rect) in rects.enumerated() {
                #expect(abs(rect.minX - (Double(column) / 4)) <= 0.000001)
                #expect(rect.minY == 0)
                #expect(abs(rect.width - 0.25) <= 0.000001)
                #expect(rect.height == 1)
            }

            let context = try #require(CGContext(
                data: nil, width: sheet.width, height: sheet.height,
                bitsPerComponent: 8, bytesPerRow: sheet.width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue
                    | CGImageAlphaInfo.premultipliedLast.rawValue
            ))
            context.draw(sheet, in: CGRect(x: 0, y: 0, width: sheet.width, height: sheet.height))
            let pixels = try #require(context.data).assumingMemoryBound(to: UInt8.self)
            let hasTransparency = stride(from: 3, to: sheet.width * sheet.height * 4, by: 4)
                .contains { pixels[$0] != 255 }
            #expect(!hasTransparency, "\(type.rawValue) 배경에 투명한 픽셀이 있다")
        }
    }

    @Test("매니페스트가 시트 격자를 벗어나면 아무 프레임도 주지 않는다") func manifestOutsideSheetGridGivesNoFrames() throws {
        let manifest = try loadManifest()
        let clip = try #require(manifest.clip(named: WeatherType.clouds.rawValue))

        let rects = manifest.unitRects(
            of: clip,
            sheetPixelSize: CGSize(width: manifest.frameWidth, height: manifest.frameHeight)
        )

        #expect(rects.isEmpty)
    }

    @Test("매니페스트 클립 이름이 날씨 케이스와 일대일이다") func manifestClipNamesMatchWeatherCasesOneToOne() throws {
        let manifest = try loadManifest()

        #expect(
            Set(manifest.clips.map(\.name)) ==
                Set(WeatherType.allCases.map(\.rawValue))
        )
        #expect(manifest.clips.allSatisfy { $0.row == 0 }, "날씨 시트는 한 줄씩이다")
    }
}
