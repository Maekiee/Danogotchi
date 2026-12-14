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
                            .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                            .listRowBackground(AppColor.card)
                    }
                } header: {
                    Text(category.description)
                        .font(AppFont.font(.medium, size: 17))
                        .foregroundStyle(AppColor.textPrimary)
                        .textCase(nil)
                        .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 0))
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

    @ViewBuilder
    private func row(_ menu: SettingMenu) -> some View {
        let identifier = "setting.menu.\(menu.action.rawValue)"
        switch menu.action {
        case .studyReminder:
            HStack {
                title(menu)
                Spacer()
                Toggle(menu.title, isOn: $store.isReminderOn)
                    .labelsHidden()
                    // 스위치가 자기 틀보다 2pt 오른쪽까지 그려진다
                    .padding(.trailing, 2)
                    .accessibilityIdentifier("setting.reminderSwitch")
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
        case .appearanceMode:
            HStack {
                title(menu)
                Spacer()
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
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
        case .appVersion:
            HStack {
                title(menu)
                Spacer()
                Text(store.appVersion)
                    .foregroundStyle(AppColor.textSecondary)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
        case .searchTheme, .inquiry, .appStore, .privacyPolicy:
            Button {
                store.send(.menuTapped(menu.action))
            } label: {
                HStack {
                    title(menu)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(.tertiaryLabel))
                        .padding(.trailing, 2)
                }
            }
            .accessibilityIdentifier(identifier)
        }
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
