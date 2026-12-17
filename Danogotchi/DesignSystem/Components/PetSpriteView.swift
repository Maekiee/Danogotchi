import OSLog
import SwiftUI

/// 펫 스프라이트. `stillFrameIndex`를 주면 그 칸만 세우고 재생하지 않는다
struct PetSpriteView: View {
    let sheetName: String
    let clip: PetSpriteClip
    var stillFrameIndex: Int?

    var body: some View {
        sprite
    }

    private var sprite: SpriteSheetView? {
        guard let manifest = PetSpriteSheet.manifest,
              let info = manifest.clip(clip),
              let sheet = SpriteSheetLoader.sheet(named: sheetName) else {
            AppLogger.ui.error(
                "스프라이트 로드 실패 — sheet: \(sheetName, privacy: .public), clip: \(clip.rawValue, privacy: .public)"
            )
            return nil
        }

        let rects = manifest.unitRects(of: info, sheetPixelSize: CGSize(width: sheet.width, height: sheet.height))
        guard !rects.isEmpty else {
            AppLogger.ui.error("클립이 시트 격자를 벗어남 — clip: \(clip.rawValue, privacy: .public)")
            return nil
        }
        let key = "\(sheetName)/\(clip.rawValue)"
        if let stillFrameIndex {
            guard rects.indices.contains(stillFrameIndex) else { return nil }
            return SpriteSheetView(key: key, sheet: sheet, frames: [rects[stillFrameIndex]], fps: 0, loops: false)
        }
        return SpriteSheetView(key: key, sheet: sheet, frames: info.playbackOrder(of: rects), fps: info.fps, loops: info.loop)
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
