import SwiftUI

extension View {
    /// 둥근 모서리 안쪽에 테두리를 그린다
    public func roundedBorder(_ color: Color, width: CGFloat, radius: CGFloat) -> some View {
        overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(color, lineWidth: width))
    }
}
