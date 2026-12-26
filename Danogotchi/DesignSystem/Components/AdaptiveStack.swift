import SwiftUI

/// 접근성 글자 크기에서는 세로로, 그 밖에는 가로로 쌓는 스택
public struct AdaptiveStack<Content: View>: View {
    let horizontal: HStackLayout
    let vertical: VStackLayout
    let content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(horizontal: HStackLayout, vertical: VStackLayout, @ContentBuilder content: () -> Content) {
        self.horizontal = horizontal
        self.vertical = vertical
        self.content = content()
    }

    public var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(vertical) : AnyLayout(horizontal)
        layout { content }
    }
}

#if DEBUG
    #Preview("AdaptiveStack") {
        AdaptiveStack(
            horizontal: HStackLayout(spacing: AppSpacing.space12),
            vertical: VStackLayout(spacing: AppSpacing.space12)
        ) {
            Text("왼쪽 글자")
            Text("오른쪽 글자")
        }
        .font(AppFont.body)
        .foregroundStyle(AppColor.textPrimary)
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
