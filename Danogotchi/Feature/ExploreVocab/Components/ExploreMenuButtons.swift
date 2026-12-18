import ComposableArchitecture
import SwiftUI

/// 네 모서리의 메뉴 버튼과 아래 가운데의 학습하기 버튼
struct ExploreMenuButtons: View {
    let store: StoreOf<ExploreVocabFeature>

    var body: some View {
        VStack {
            HStack {
                CircularIconButton(systemName: "gearshape") { store.send(.menuButtonTapped(.setting)) }
                    .accessibilityIdentifier("explore.setting")
                Spacer()
                CircularIconButton(systemName: "calendar") { store.send(.menuButtonTapped(.calendar)) }
                    .accessibilityIdentifier("explore.studyStats")
            }
            Spacer()
            HStack {
                CircularIconButton(systemName: "square.grid.2x2") { store.send(.menuButtonTapped(.library)) }
                    .accessibilityIdentifier("explore.library")
                Spacer()
                CircularIconButton(assetNamed: "pet-icon") { store.send(.menuButtonTapped(.pet)) }
                    .accessibilityIdentifier("explore.pet")
            }
            .overlay { ExploreStartLearningButton(store: store) }
        }
        .padding(.horizontal, AppSpacing.space20)
        .padding(.top, AppSpacing.space8)
        .padding(.bottom, AppSpacing.space20)
        // 온보딩의 키보드가 내려가는 동안 아래 버튼이 밀려 올라가지 않게 한다
        .ignoresSafeArea(.keyboard)
    }
}
