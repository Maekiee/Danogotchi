import ComposableArchitecture
import SwiftUI

struct OnboardingFlowView: View {
    @Bindable var store: StoreOf<OnboardingFlowFeature>
    /// 내 사진 테마를 자를 화면 비율
    let screenAspectRatio: CGFloat
    /// 온보딩이 아직 보이는 단계인지, 이름 화면의 화면 진입 기록에 쓴다
    var isActive: () -> Bool = { true }

    var body: some View {
        NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
            root
        } destination: { store in
            switch store.case {
            case let .searchTheme(store): SearchThemeView(store: store)
            case let .eggSelection(store): EggSelectionView(store: store)
            case let .petName(store): OnboardingPetNameView(store: store, isFlowActive: isActive)
            }
        }
        .fullScreenCover(
            item: $store.scope(state: \.photoTheme, action: \.photoTheme),
            onDismiss: {
                CrashReporter.screenDidAppear("SearchThemeViewController")
                store.send(.photoThemeDismissed)
            },
            content: { store in
                NavigationStack {
                    PhotoThemeView(store: store, targetAspectRatio: screenAspectRatio)
                }
            }
        )
        .alert($store.scope(state: \.alert, action: \.alert))
    }

    @ContentBuilder
    private var root: some View {
        switch store.scope(state: \.root, action: \.root).case {
        case let .interest(store): OnboardingInterestView(store: store)
        case let .eggSelection(store): EggSelectionView(store: store)
        }
    }
}
