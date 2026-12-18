import ComposableArchitecture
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
