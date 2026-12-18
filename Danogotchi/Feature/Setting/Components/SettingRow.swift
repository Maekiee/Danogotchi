import ComposableArchitecture
import SwiftUI

/// 설정 메뉴 한 줄, 메뉴 종류에 따라 스위치·선택·값·이동을 보인다
struct SettingRow: View {
    @Bindable var store: StoreOf<SettingFeature>
    let menu: SettingMenu

    var body: some View {
        switch menu.action {
        case .studyReminder:
            SettingLabeledRow(menu: menu) {
                Toggle(menu.title, isOn: $store.isReminderOn)
                    .labelsHidden()
                    // 스위치가 자기 틀보다 2pt 오른쪽까지 그려진다
                    .padding(.trailing, AppSpacing.space2)
                    .accessibilityIdentifier("setting.reminderSwitch")
            }
        case .appearanceMode:
            SettingLabeledRow(menu: menu) {
                Picker(menu.title, selection: $store.appearanceMode) {
                    ForEach(AppearanceMode.allCases, id: \.self) { mode in
                        Image(systemName: mode.symbolName)
                            .accessibilityLabel(mode.title)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .accessibilityIdentifier("setting.appearanceControl")
            }
        case .appVersion:
            SettingLabeledRow(menu: menu) {
                Text(store.appVersion)
                    .foregroundStyle(AppColor.textSecondary)
            }
        case .searchTheme, .inquiry, .appStore, .privacyPolicy:
            Button {
                store.send(.menuTapped(menu.action))
            } label: {
                HStack {
                    SettingMenuTitle(icon: menu.icon, title: menu.title)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        // `.tertiary`만 쓰면 버튼 틴트를 따라간다
                        .foregroundStyle(Color.primary.tertiary)
                        // UIKit 목록의 화살표 자리와 맞춘다
                        .padding(.trailing, AppSpacing.space2)
                }
            }
            .accessibilityIdentifier("setting.menu.\(menu.action.rawValue)")
        }
    }
}
