import SwiftUI

/// 기본보다 큰 글자에서만 여러 줄을 가운데로 맞춘다. 항상 맞추면 기본 크기의 한 줄 글자도 1픽셀 움직인다
private struct CenteredLinesModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        content.multilineTextAlignment(dynamicTypeSize > .large ? .center : .leading)
    }
}

extension View {
    /// 글자가 커져 줄이 나뉘는 버튼·안내 문구에 쓴다
    public func centeredLinesWhenEnlarged() -> some View {
        modifier(CenteredLinesModifier())
    }
}
