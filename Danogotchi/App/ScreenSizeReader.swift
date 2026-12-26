import DesignSystem
import SwiftUI

/// 루트 화면의 전체 크기(안전 영역·키보드 영역 포함)를 픽셀로 바꿔 기록
struct ScreenSizeReader<Content: View>: View {
    let screenSize: ScreenSize
    @ContentBuilder let content: () -> Content

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        ZStack {
            AppColor.background
                .onGeometryChange(for: CGSize.self) { [displayScale] proxy in
                    CGSize(width: proxy.size.width * displayScale, height: proxy.size.height * displayScale)
                } action: { pixels in
                    guard pixels.width > 0, pixels.height > 0 else { return }
                    screenSize.pixels = pixels
                }
                .ignoresSafeArea()
            if screenSize.pixels != .zero {
                content()
                    .environment(\.screenPixelSize, screenSize.pixels)
            }
        }
    }
}
