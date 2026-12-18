import ComposableArchitecture
import SwiftUI

struct SettingView: View {
    @Bindable var store: StoreOf<SettingFeature>

    var body: some View {
        List {
            ForEach(SettingMenu.Category.allCases, id: \.self) { category in
                Section {
                    ForEach(category.list, id: \.action) { menu in
                        row(menu)
                            .frame(minHeight: 52)
                            .listRowInsets(EdgeInsets(top: 0, leading: AppSpacing.space20, bottom: 0, trailing: AppSpacing.space20))
                            .listRowBackground(AppColor.card)
                    }
                } header: {
                    Text(category.description)
                        .font(AppFont.scaled(.medium, size: 17, relativeTo: .headline))
                        .foregroundStyle(AppColor.textPrimary)
                        .textCase(nil)
                        .listRowInsets(EdgeInsets(
                            top: AppSpacing.space8,
                            leading: AppSpacing.space4,
                            bottom: AppSpacing.space8,
                            trailing: 0
                        ))
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(AppColor.groupedBackground)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    store.send(.closeButtonTapped)
                } label: {
                    Image(systemName: "xmark")
                }
                .accessibilityIdentifier("setting.close")
            }
        }
        .onAppear {
            CrashReporter.screenDidAppear("SettingTabViewController")
            store.send(.appeared)
        }
        .alert($store.scope(state: \.alert, action: \.alert))
    }

    @ContentBuilder
    private func row(_ menu: SettingMenu) -> some View {
        switch menu.action {
        case .studyReminder:
            labeled(menu) {
                Toggle(menu.title, isOn: $store.isReminderOn)
                    .labelsHidden()
                    // 스위치가 자기 틀보다 2pt 오른쪽까지 그려진다
                    .padding(.trailing, AppSpacing.space2)
                    .accessibilityIdentifier("setting.reminderSwitch")
            }
        case .appearanceMode:
            labeled(menu) {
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
            labeled(menu) {
                Text(store.appVersion)
                    .foregroundStyle(AppColor.textSecondary)
            }
        case .searchTheme, .inquiry, .appStore, .privacyPolicy:
            Button {
                store.send(.menuTapped(menu.action))
            } label: {
                HStack {
                    title(menu)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        // `.tertiary`만 쓰면 버튼 틴트를 따라간다
                        .foregroundStyle(Color.primary.tertiary)
                        // UIKit 목록의 화살표 자리와 맞춘다
                        .padding(.trailing, AppSpacing.space2)
                }
            }
            .accessibilityIdentifier(identifier(menu))
        }
    }

    /// 제목과 오른쪽 요소를 한 줄에 놓는다. 행 식별자는 컨테이너에 붙여 안쪽 요소의 식별자를 남긴다
    private func labeled(_ menu: SettingMenu, @ContentBuilder trailing: () -> some View) -> some View {
        HStack {
            title(menu)
            Spacer()
            trailing()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier(menu))
    }

    private func identifier(_ menu: SettingMenu) -> String {
        "setting.menu.\(menu.action.rawValue)"
    }

    private func title(_ menu: SettingMenu) -> some View {
        Text(verbatim: "\(menu.icon)   \(menu.title)")
            .foregroundStyle(Color.primary)
    }
}

#if DEBUG
    #Preview("SettingView") {
        NavigationStack {
            SettingView(store: Store(initialState: SettingFeature.State()) {
                SettingFeature()
            } withDependencies: {
                $0.settingClient.appVersion = { "v 1.2.3" }
                $0.settingClient.isReminderEnabled = { true }
                $0.settingClient.appearanceMode = { .light }
            })
        }
    }
#endif
