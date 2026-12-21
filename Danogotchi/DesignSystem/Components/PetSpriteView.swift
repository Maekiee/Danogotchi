import OSLog
import SwiftUI

/// 펫 스프라이트. `stillFrameIndex`를 주면 그 칸만 세우고 재생하지 않는다
struct PetSpriteView: View {
    let sheetName: String
    let clip: PetSpriteClip
    var stillFrameIndex: Int?

    var body: some View {
        if let manifest = SpriteSheetManifest.pet,
           let info = manifest.clip(named: clip.rawValue),
           let sheet = SpriteSheetLoader.sheet(named: sheetName) {
            let rects = manifest.unitRects(of: info, sheetPixelSize: CGSize(width: sheet.width, height: sheet.height))
            let key = "\(sheetName)/\(clip.rawValue)"
            if rects.isEmpty {
                // swiftlint:disable:next redundant_discardable_let - 빌더 안에서는 `_ =`가 컴파일되지 않는다
                let _ = AppLogger.ui.error("클립이 시트 격자를 벗어남 — clip: \(clip.rawValue, privacy: .public)")
            } else if let stillFrameIndex {
                if rects.indices.contains(stillFrameIndex) {
                    SpriteSheetView(key: key, sheet: sheet, frames: [rects[stillFrameIndex]], fps: 0, loops: false)
                }
            } else {
                SpriteSheetView(
                    key: key, sheet: sheet, frames: info.playbackOrder(of: rects), fps: info.fps, loops: info.loop
                )
            }
        } else {
            // swiftlint:disable:next redundant_discardable_let - 빌더 안에서는 `_ =`가 컴파일되지 않는다
            let _ = AppLogger.ui.error(
                "스프라이트 로드 실패 — sheet: \(sheetName, privacy: .public), clip: \(clip.rawValue, privacy: .public)"
            )
        }
    }
}

#if DEBUG
    #Preview("PetSpriteView") {
        HStack(spacing: AppSpacing.space16) {
            PetSpriteView(sheetName: PetType.sprout.sheetName(level: 0), clip: .idle)
            PetSpriteView(sheetName: PetType.sprout.sheetName(level: 0), clip: .idle, stillFrameIndex: 1)
        }
        .frame(height: 160)
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
