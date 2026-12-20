import SwiftUI

/// 접근성 글자 크기에서는 세로로, 그 밖에는 가로로 쌓는 스택
struct AdaptiveStack<Content: View>: View {
    let horizontal: HStackLayout
    let vertical: VStackLayout
    @ContentBuilder let content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(vertical) : AnyLayout(horizontal)
        layout { content }
    }
}
