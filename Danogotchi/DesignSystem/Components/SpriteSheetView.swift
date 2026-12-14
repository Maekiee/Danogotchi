import SwiftUI

/// 시트에서 칸을 잘라 재생 순서대로 보여 준다. 칸 사이는 보간하지 않는다
struct SpriteSheetView: View {
    /// 바뀌면 처음부터 다시 재생한다
    let key: String
    let sheet: CGImage
    /// 재생 순서대로 놓은 유닛 사각형
    let frames: [CGRect]
    let fps: Double
    let loops: Bool
    /// true면 비율을 무시하고 영역을 채운다
    var stretches = false

    @State private var animation: SpriteAnimation?

    var body: some View {
        if frames.count > 1, fps > 0 {
            TimelineView(.animation(minimumInterval: 1 / fps)) { context in
                let index = current(at: context.date)
                    .frameIndex(at: context.date, frameCount: frames.count, fps: fps, loops: loops)
                image(of: frames[index])
            }
            .onChange(of: key, initial: true) { animation = current(at: .now) }
        } else if let first = frames.first {
            image(of: first)
        }
    }

    private func current(at date: Date) -> SpriteAnimation {
        animation?.updated(key: key, now: date) ?? SpriteAnimation(key: key, startedAt: date)
    }

    @ViewBuilder private func image(of unitRect: CGRect) -> some View {
        let width = CGFloat(sheet.width), height = CGFloat(sheet.height)
        let pixelRect = CGRect(
            x: (unitRect.minX * width).rounded(), y: (unitRect.minY * height).rounded(),
            width: (unitRect.width * width).rounded(), height: (unitRect.height * height).rounded()
        )
        if let cropped = sheet.cropping(to: pixelRect) {
            let image = Image(decorative: cropped, scale: 1).interpolation(.none).resizable()
            if stretches {
                image
            } else {
                image.scaledToFit()
            }
        }
    }
}
