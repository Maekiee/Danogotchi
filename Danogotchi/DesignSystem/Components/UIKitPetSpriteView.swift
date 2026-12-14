import OSLog
import UIKit

final class UIKitPetSpriteView: UIView {
    static let animationKey = "petSprite"

    private var current: (sheetName: String, clip: PetSpriteClip)?

    init() {
        super.init(frame: .zero)
        layer.magnificationFilter = .nearest
        layer.contentsGravity = .resizeAspect
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func render(sheetName: String, clip: PetSpriteClip) {
        let isSameState = current?.sheetName == sheetName && current?.clip == clip
        guard !isSameState || layer.animation(forKey: Self.animationKey) == nil,
              let frames = frames(sheetName: sheetName, clip: clip),
              let firstFrame = frames.rects.first else { return }

        current = (sheetName, clip)
        show(sheet: frames.sheet, rect: firstFrame)

        guard frames.rects.count > 1, frames.info.fps > 0 else { return }
        layer.add(
            makeAnimation(rects: frames.info.playbackOrder(of: frames.rects), clip: frames.info),
            forKey: Self.animationKey
        )
    }
    
    /// 애니메이션 없는 정적 이미지 표시
    func renderStill(sheetName: String, clip: PetSpriteClip, frameIndex: Int) {
        guard let frames = frames(sheetName: sheetName, clip: clip),
              frames.rects.indices.contains(frameIndex) else { return }

        show(sheet: frames.sheet, rect: frames.rects[frameIndex])
    }

    /// 시트와 클립을 유닛 사각형 목록으로 변환
    private func frames(sheetName: String, clip: PetSpriteClip) -> (sheet: CGImage, rects: [CGRect], info: PetSpriteSheet.Clip)? {
        guard let manifest = PetSpriteSheet.manifest,
              let info = manifest.clip(clip),
              let sheet = UIImage(named: sheetName)?.cgImage else {
            AppLogger.ui.error(
                "스프라이트 로드 실패 — sheet: \(sheetName, privacy: .public), clip: \(clip.rawValue, privacy: .public)"
            )
            return nil
        }

        let rects = manifest.unitRects(
            of: info,
            sheetPixelSize: CGSize(width: sheet.width, height: sheet.height)
        )
        guard !rects.isEmpty else {
            AppLogger.ui.error("클립이 시트 격자를 벗어남 — clip: \(clip.rawValue, privacy: .public)")
            return nil
        }
        return (sheet, rects, info)
    }

    private func show(sheet: CGImage, rect: CGRect) {
        layer.contents = sheet
        layer.contentsRect = rect
        layer.removeAnimation(forKey: Self.animationKey)
    }

    private func makeAnimation(rects: [CGRect], clip: PetSpriteSheet.Clip) -> CAKeyframeAnimation {
        let animation = CAKeyframeAnimation(keyPath: "contentsRect")
        animation.values = rects.map { NSValue(cgRect: $0) }
        animation.keyTimes = (0...rects.count).map { NSNumber(value: Double($0) / Double(rects.count)) }
        animation.calculationMode = .discrete
        animation.duration = Double(rects.count) / clip.fps
        animation.repeatCount = clip.loop ? .infinity : 1
        animation.isRemovedOnCompletion = false
        animation.fillMode = .forwards
        return animation
    }
}
