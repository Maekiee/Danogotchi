import OSLog
import SwiftUI

/// 날씨 배경 스프라이트. 비율을 무시하고 영역을 채운다
struct WeatherSpriteView: View {
    private static let sheetName = "weatherBackgroundSheet"

    let type: WeatherType

    var body: some View {
        if let manifest = SpriteSheetManifest.weather,
           let info = manifest.clip(named: type.rawValue),
           let sheet = SpriteSheetLoader.sheet(named: Self.sheetName) {
            let rects = manifest.unitRects(of: info, sheetPixelSize: CGSize(width: sheet.width, height: sheet.height))
            if rects.isEmpty {
                // swiftlint:disable:next redundant_discardable_let - 빌더 안에서는 `_ =`가 컴파일되지 않는다
                let _ = AppLogger.ui.error("날씨 클립이 시트 격자를 벗어남 — clip: \(type.rawValue, privacy: .public)")
            } else {
                SpriteSheetView(key: type.rawValue, sheet: sheet, frames: rects, fps: info.fps, loops: info.loop, stretches: true)
            }
        } else {
            // swiftlint:disable:next redundant_discardable_let - 빌더 안에서는 `_ =`가 컴파일되지 않는다
            let _ = AppLogger.ui.error("날씨 스프라이트 로드 실패 — clip: \(type.rawValue, privacy: .public)")
        }
    }
}

#if DEBUG
    #Preview("WeatherSpriteView") {
        WeatherSpriteView(type: .rain)
            .aspectRatio(3.0 / 2.0, contentMode: .fit)
    }
#endif
