import SwiftUI

extension View {
    /// 뒤로 버튼에 앞 화면 제목을 보이지 않는다
    @ContentBuilder
    func minimalBackButton() -> some View {
        if #available(iOS 26, *) {
            // iOS 26부터는 기본이 화살표뿐이고, editor 역할은 제목을 왼쪽으로 붙인다
            self
        } else {
            toolbarRole(.editor)
        }
    }
}
