import OSLog
import UIKit

final class UIKitWeatherSpriteView: UIView {
    static let animationKey = "weatherSprite"
    private static let sheetName = "weatherBackgroundSheet"

    private var current: WeatherType?

    init() {
        super.init(frame: .zero)
        layer.magnificationFilter = .nearest
        layer.contentsGravity = .resize
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func render(_ type: WeatherType) {
        guard current != type || layer.animation(forKey: Self.animationKey) == nil else { return }

        guard let manifest = WeatherSpriteSheet.manifest,
              let info = manifest.clip(type),
              let sheet = UIImage(named: Self.sheetName)?.cgImage else {
            AppLogger.ui.error("날씨 스프라이트 로드 실패 — clip: \(type.rawValue, privacy: .public)")
            return
        }

        let rects = manifest.unitRects(
            of: info,
            sheetPixelSize: CGSize(width: sheet.width, height: sheet.height)
        )
        guard let firstFrame = rects.first else {
            AppLogger.ui.error("날씨 클립이 시트 격자를 벗어남 — clip: \(type.rawValue, privacy: .public)")
            return
        }

        current = type
        layer.contents = sheet
        layer.contentsRect = firstFrame
        layer.removeAnimation(forKey: Self.animationKey)

        guard rects.count > 1, info.fps > 0 else { return }
        layer.add(makeAnimation(rects: rects, clip: info), forKey: Self.animationKey)
    }

    private func makeAnimation(rects: [CGRect], clip: WeatherSpriteSheet.Clip) -> CAKeyframeAnimation {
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
