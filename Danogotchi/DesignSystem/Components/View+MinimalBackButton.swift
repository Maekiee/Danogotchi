import SwiftUI

extension View {
    /// 뒤로 버튼에 앞 화면 제목을 보이지 않는다
    @ContentBuilder
    public func minimalBackButton() -> some View {
        if #available(iOS 26, *) {
            self
        } else {
            toolbarRole(.editor)
        }
    }
}
