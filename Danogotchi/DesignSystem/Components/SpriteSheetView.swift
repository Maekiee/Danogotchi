import SwiftUI

/// 시트에서 칸을 잘라 재생 순서대로 보여 준다. 칸 사이는 보간하지 않는다
struct SpriteSheetView: View {
    let key: String
    let sheet: CGImage
    let frames: [CGRect]
    let fps: Double
    let loops: Bool
    var stretches = false

    @State private var animation: SpriteAnimation?

    var body: some View {
        let images = frames.compactMap(crop)
        if images.count > 1, fps > 0 {
            TimelineView(.animation(minimumInterval: 1 / fps)) { context in
                let index = current(at: context.date)
                    .frameIndex(at: context.date, frameCount: images.count, fps: fps, loops: loops)
                image(of: images[index])
            }
            .onChange(of: key, initial: true) { animation = current(at: .now) }
        } else if let first = images.first {
            image(of: first)
        }
    }

    private func current(at date: Date) -> SpriteAnimation {
        animation?.updated(key: key, now: date) ?? SpriteAnimation(key: key, startedAt: date)
    }

    private func crop(_ unitRect: CGRect) -> CGImage? {
        let width = CGFloat(sheet.width), height = CGFloat(sheet.height)
        return sheet.cropping(to: CGRect(
            x: (unitRect.minX * width).rounded(), y: (unitRect.minY * height).rounded(),
            width: (unitRect.width * width).rounded(), height: (unitRect.height * height).rounded()
        ))
    }

    // swiftlint:disable:next swiftui_view_helper - 한 body의 재생·정지 두 갈래에서 쓰는 같은 칸 그리기
    @ContentBuilder private func image(of frame: CGImage) -> some View {
        let image = Image(decorative: frame, scale: 1).interpolation(.none).resizable()
        if stretches {
            image
        } else {
            image.scaledToFit()
        }
    }
}
