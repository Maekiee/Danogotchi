import SwiftUI

/// 루트 화면의 전체 크기(안전 영역·키보드 영역 포함)를 픽셀로 바꿔 기록
struct ScreenSizeReader<Content: View>: View {
    let screenSize: ScreenSize
    /// 크기가 바뀌면 다시 그리도록 body 안에서 만든다
    @ViewBuilder let content: () -> Content

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        content().background {
            Color.clear
                .onGeometryChange(for: CGSize.self) { [displayScale] proxy in
                    CGSize(width: proxy.size.width * displayScale, height: proxy.size.height * displayScale)
                } action: { pixels in
                    screenSize.pixels = pixels
                }
                .ignoresSafeArea()
        }
    }
}
