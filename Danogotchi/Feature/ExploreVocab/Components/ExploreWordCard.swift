import ComposableArchitecture
import SwiftUI

/// 한 화면을 채우는 단어 카드 한 장
struct ExploreWordCard: View {
    let store: StoreOf<ExploreVocabFeature>
    let item: VocabDisplayInfo

    var body: some View {
        CardBlurView(
            title: item.cardTitle,
            subtitle: item.cardSubtitle,
            learningCount: item.learningCount,
            progress: item.accuracy,
            isSpeaking: store.speakingText == item.cardTitle,
            isSaved: item.isSaved,
            showsSaveButton: item.word.isSaveable,
            onSpeakerTap: { store.send(.speakButtonTapped(item.cardTitle)) },
            onSaveTap: { store.send(.saveButtonTapped(item)) }
        )
        .padding(.horizontal, AppSpacing.space16)
        // 큰 글자에서 길어진 카드가 버튼 밑으로 들어가지 않게 함(상단 안전 영역 최대 68 + 여백 8 + 버튼 48보다 크게)
        .padding(.vertical, 128)
    }
}
