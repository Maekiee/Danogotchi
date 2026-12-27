import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

struct SettingView: View {
    @Bindable var store: StoreOf<SettingFeature>

    var body: some View {
        List {
            ForEach(SettingMenu.Category.allCases, id: \.self) { category in
                Section {
                    ForEach(category.list, id: \.action) { menu in
                        SettingRow(store: store, menu: menu)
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
                Button("설정 닫기", systemImage: "xmark") { store.send(.closeButtonTapped) }
                    .accessibilityIdentifier("setting.close")
            }
        }
        .onAppear { store.send(.appeared) }
        .alert($store.scope(\.$alert, action: \.alert))
    }
}

#if DEBUG
    #Preview("SettingView") {
        NavigationStack {
            SettingView(store: Store(initialState: SettingFeature.State()) {
                SettingFeature()
            } withDependencies: {
                $0.settingClient.appInfo = {
                    AppInfo(appVersion: "1.2.3", deviceModel: "iPhone18,3", systemVersion: "27.0", installationID: "ID")
                }
                $0.settingClient.isReminderEnabled = { true }
                $0.settingClient.appearanceMode = { .light }
            })
        }
    }
#endif
