import CoreGraphics
@testable import DesignSystem
@testable import Domain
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
    }
}
