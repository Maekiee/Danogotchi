import ComposableArchitecture
import SwiftUI

struct EggSelectionView: View {
    let store: StoreOf<EggSelectionFeature>

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("함께할 알을 골라주세요")
                .font(AppFont.screenTitle)
                .foregroundStyle(AppColor.textPrimary)
            EggSelectionGrid(store: store)
                .padding(.top, AppSpacing.space24)
            Button(String(localized: "다음")) { store.send(.nextButtonTapped) }
                .buttonStyle(.primaryFill)
                .disabled(!store.isNextEnabled)
                .accessibilityIdentifier("egg.next")
                .padding(.top, AppSpacing.space16)
        }
        .padding(.top, AppSpacing.space32)
        .padding([.horizontal, .bottom], AppSpacing.space20)
        .background(AppColor.background)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { CrashReporter.screenDidAppear("EggSelectionViewController") }
    }
}

#if DEBUG
    #Preview("EggSelectionView") {
        EggSelectionView(
            store: Store(initialState: EggSelectionFeature.State(selectedType: .sprout)) {
                EggSelectionFeature()
            }
        )
    }
#endif
