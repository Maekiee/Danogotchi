import SwiftUI

/// 제목과 오른쪽 요소를 한 줄에 놓는다. 행 식별자는 컨테이너에 붙여 안쪽 요소의 식별자를 남긴다
struct SettingLabeledRow<Trailing: View>: View {
    let menu: SettingMenu
    @ContentBuilder let trailing: Trailing

    var body: some View {
        HStack {
            SettingMenuTitle(icon: menu.icon, title: menu.title)
            Spacer()
            trailing
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("setting.menu.\(menu.action.rawValue)")
    }
}
