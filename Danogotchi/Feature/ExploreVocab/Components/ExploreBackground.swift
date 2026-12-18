import SwiftUI

/// 화면을 채우는 테마 이미지 배경, 바뀌면 교차 전환
struct ExploreBackground: View {
    let themeImage: CGImage?

    var body: some View {
        AppColor.background
            .overlay {
                if let themeImage {
                    Image(decorative: themeImage, scale: 1)
                        .resizable()
                        .scaledToFill()
                        .id(themeImage)
                        .transition(.opacity)
                }
            }
            .clipped()
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.3), value: themeImage)
    }
}
