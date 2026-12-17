import SwiftUI

/// 접근성 글자 크기에서만 여러 줄을 가운데로 맞춘다. 항상 맞추면 기본 크기의 한 줄 글자도 1픽셀 움직인다
private struct CenteredLinesModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        content.multilineTextAlignment(dynamicTypeSize.isAccessibilitySize ? .center : .leading)
    }
}

extension View {
    /// 글자가 커져 줄이 나뉘는 버튼·안내 문구에 쓴다
    func centeredLinesAtAccessibilitySizes() -> some View {
        modifier(CenteredLinesModifier())
    }
}
