import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

/// 설정 메뉴 한 줄, 메뉴 종류에 따라 스위치·선택·값·이동을 보인다
struct SettingRow: View {
    @Bindable var store: StoreOf<SettingFeature>
    let menu: SettingMenu

    var body: some View {
        switch menu.action {
        case .studyReminder:
            SettingLabeledRow(menu: menu) {
                Toggle(menu.title, isOn: $store.isReminderOn.sending(\.reminderToggled))
                    .labelsHidden()
                    .padding(.trailing, AppSpacing.space2)
                    .accessibilityIdentifier("setting.reminderSwitch")
            }

        case .appearanceMode:
            SettingLabeledRow(menu: menu) {
                Picker(menu.title, selection: $store.appearanceMode.sending(\.appearanceModeSelected)) {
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
                Text(store.appInfo?.versionTitle ?? "")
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
                        .foregroundStyle(AppColor.textPrimary.tertiary)
                        .padding(.trailing, AppSpacing.space2)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityIdentifier("setting.menu.\(menu.action.rawValue)")
        }
    }
}
