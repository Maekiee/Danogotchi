@testable import Danogotchi
import Testing
import UIKit

/// 매니페스트(`weather.json`)와 시트 에셋이 어긋나면 화면에 빈 칸이 조용히 렌더된다.
/// 실제로 한 번 어긋나 있었다 — 그 불일치를 테스트에서 잡는 게 이 파일의 목적이다.
@MainActor
final class WeatherSpriteTests {
    private func loadManifest() throws -> WeatherSpriteSheet {
        try #require(WeatherSpriteSheet.manifest, "weather.json을 번들에서 읽지 못했다")
    }

    private func loadSheet() throws -> CGImage {
        try #require(UIImage(named: "weatherBackgroundSheet")?.cgImage, "weatherBackgroundSheet 로드 실패")
    }

    @Test("날씨 일곱 종류가 모두 시트 격자 안에 들어간다") func allSevenWeathersFitInSheetGrid() throws {
        let manifest = try loadManifest()
        let sheet = try loadSheet()
        let size = CGSize(width: sheet.width, height: sheet.height)

        for type in WeatherType.allCases {
            let clip = try #require(manifest.clip(type), "\(type.rawValue)가 매니페스트에 없다")

            // 격자를 벗어나면 unitRects가 빈 배열을 준다 — 프레임 수가 그대로 나와야 정상이다
            #expect(
                manifest.unitRects(of: clip, sheetPixelSize: size).count ==
                    clip.frameCount,
                "\(type.rawValue) 프레임 수 불일치"
            )
        }
    }

    @Test("유닛 사각형은 선언된 프레임 크기를 사용한다") func unitRectUsesDeclaredFrameSize() throws {
        let manifest = try loadManifest()
        let clip = WeatherSpriteSheet.Clip(
            name: "test",
            row: 1,
            frameCount: 2,
            fps: 1,
            loop: false
        )
        let sheet = try loadSheet()
        let rects = manifest.unitRects(
            of: clip,
            sheetPixelSize: CGSize(width: sheet.width, height: sheet.height)
        )

        #expect(rects.count == clip.frameCount)
        // 같은 클립은 같은 행에 머문다
        #expect(Set(rects.map(\.minY)).count == 1)

        let width = CGFloat(manifest.frameWidth) / CGFloat(sheet.width)
        let height = CGFloat(manifest.frameHeight) / CGFloat(sheet.height)
        for (index, rect) in rects.enumerated() {
            #expect(abs(rect.width - width) <= .ulpOfOne)
            #expect(abs(rect.minX - (CGFloat(index) * width)) <= .ulpOfOne)
            #expect(abs(rect.height - height) <= .ulpOfOne)
            #expect(abs(rect.minY - height) <= .ulpOfOne)
        }
        #expect(try abs((#require(rects.last).maxX) - (CGFloat(clip.frameCount) * width)) <= .ulpOfOne)
    }

    @Test("배경은 1200x800 프레임 4열 7행으로 빈틈없이 채워진다") func backgroundFills1200x800FramesIn4ColumnsBy7Rows() throws {
        let manifest = try loadManifest()
        let sheet = try loadSheet()
        #expect(manifest.frameWidth == 1200)
        #expect(manifest.frameHeight == 800)
        #expect(sheet.width == 4800)
        #expect(sheet.height == 5600)

        let types: [WeatherType] = [
            .thunderstorm, .drizzle, .rain, .snow, .atmosphere, .clear, .clouds
        ]
        for (row, type) in types.enumerated() {
            let clip = try #require(manifest.clip(type))
            #expect(clip.row == row)
            #expect(clip.frameCount == 4)
            #expect(clip.fps == 4)
            #expect(clip.loop)
            let rects = manifest.unitRects(
                of: clip,
                sheetPixelSize: CGSize(width: sheet.width, height: sheet.height)
            )
            #expect(rects.count == 4)
            for (column, rect) in rects.enumerated() {
                #expect(abs(rect.minX - (Double(column) / 4)) <= 0.000001)
                #expect(abs(rect.minY - (Double(row) / 7)) <= 0.000001)
                #expect(abs(rect.width - 0.25) <= 0.000001)
                #expect(abs(rect.height - (1.0 / 7.0)) <= 0.000001)
                #expect(rect.maxX <= (1.0 + 0.000001))
                #expect(rect.maxY <= (1.0 + 0.000001))
            }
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
        #expect(!hasTransparency, "배경에 투명한 픽셀이 있다")
    }

    @Test("매니페스트가 시트 격자를 벗어나면 아무 프레임도 주지 않는다") func manifestOutsideSheetGridGivesNoFrames() throws {
        let manifest = try loadManifest()
        let clip = try #require(manifest.clip(.clouds))

        // 시트가 한 칸짜리인데 클립이 row 6을 가리키는 상황
        let rects = manifest.unitRects(
            of: clip,
            sheetPixelSize: CGSize(width: manifest.frameWidth, height: manifest.frameHeight)
        )

        #expect(rects.isEmpty)
    }

    @Test("애니메이션은 프레임을 칸 단위로 끊어 무한 반복한다") func animationStepsByCellAndRepeatsForever() throws {
        let manifest = try loadManifest()
        let clip = try #require(manifest.clip(.rain))

        let view = UIKitWeatherSpriteView()
        view.render(.rain)

        let animation = try #require(
            view.layer.animation(forKey: UIKitWeatherSpriteView.animationKey) as? CAKeyframeAnimation
        )

        #expect(view.layer.contentsGravity == .resize)
        #expect(abs(animation.duration - 1) <= .ulpOfOne)
        #expect(animation.keyPath == "contentsRect")
        // 보간되면 칸이 스르륵 밀린다 — 이 한 줄이 프레임을 튀게 만든다
        #expect(animation.calculationMode == .discrete)
        #expect(animation.values?.count == clip.frameCount)
        // discrete는 값 n개에 keyTimes n+1개를 요구한다
        #expect(animation.keyTimes?.count == (clip.frameCount + 1))
        #expect(abs(animation.duration - (Double(clip.frameCount) / clip.fps)) <= .ulpOfOne)
        #expect(animation.repeatCount == .infinity)
    }

    @Test("같은 날씨로 다시 렌더하면 애니메이션을 재시작하지 않는다") func renderingSameWeatherDoesNotRestartAnimation() {
        let view = UIKitWeatherSpriteView()

        view.render(.snow)
        let first = view.layer.animation(forKey: UIKitWeatherSpriteView.animationKey)
        view.render(.snow)

        // 화면 재진입마다 날씨를 다시 받는다 — 매번 새로 붙이면 클립이 처음으로 튄다
        #expect(first === view.layer.animation(forKey: UIKitWeatherSpriteView.animationKey))
    }

    @Test("날씨가 바뀌면 애니메이션을 갈아끼운다") func changingWeatherReplacesAnimation() {
        let view = UIKitWeatherSpriteView()

        view.render(.snow)
        let snow = view.layer.animation(forKey: UIKitWeatherSpriteView.animationKey)
        view.render(.clear)

        #expect(!(snow === view.layer.animation(forKey: UIKitWeatherSpriteView.animationKey)))
    }

    @Test("매니페스트 클립 이름이 날씨 케이스와 일대일이다") func manifestClipNamesMatchWeatherCasesOneToOne() throws {
        let manifest = try loadManifest()

        // 아트 행이 없는 케이스가 늘면 빈 칸이 렌더된다
        #expect(
            Set(manifest.clips.map(\.name)) ==
                Set(WeatherType.allCases.map(\.rawValue))
        )
        #expect(Set(manifest.clips.map(\.row)).count == manifest.clips.count)
    }
}
