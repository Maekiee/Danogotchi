import SwiftUI

/// 캡슐 모양 진행 막대. 값이 바뀌면 0.25초 동안 움직인다
public struct CustomProgressView: View {
    let progress: Double
    let fillColor: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(progress: Double, fillColor: Color = AppColor.inverse) {
        self.progress = progress
        self.fillColor = fillColor
    }

    public var body: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(fillColor)
                .frame(width: proxy.size.width * min(max(progress, 0), 1))
        }
        .background(AppColor.surface)
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(AppColor.outline, lineWidth: AppBorder.thin))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: progress)
    }
}

#if DEBUG
    #Preview("CustomProgressView") {
        VStack(spacing: AppSpacing.space16) {
            CustomProgressView(progress: 0)
            CustomProgressView(progress: 0.4)
            CustomProgressView(progress: 1, fillColor: AppColor.sky)
        }
        .frame(height: 68)
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
