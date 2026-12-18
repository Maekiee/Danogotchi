import SwiftUI

/// 루트 화면의 전체 크기(안전 영역·키보드 영역 포함)를 픽셀로 바꿔 기록
struct ScreenSizeReader<Content: View>: View {
    let screenSize: ScreenSize
    /// 크기가 바뀌면 다시 그리도록 body 안에서 만든다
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
            // 크기 기록이 화면의 첫 task보다 먼저라는 보장이 없어, 0인 동안에는 시작 화면과 같은 배경색만 보인다
            if screenSize.pixels != .zero {
                content()
            }
        }
    }
}
