import ComposableArchitecture
import SwiftUI

/// 퀴즈를 루트로, 학습 완료를 전체 화면으로 띄운다
struct QuizFlowView: View {
    @Bindable var store: StoreOf<QuizFlowFeature>

    var body: some View {
        QuizView(store: store.scope(state: \.quiz, action: \.quiz))
            // 새 퀴즈로 바뀌면 화면을 새로 만든다(전환 애니메이션 없음)
            .id(store.quiz.session.id)
            .alert($store.scope(state: \.stopAlert, action: \.stopAlert))
            .fullScreenCover(
                item: $store.scope(state: \.complete, action: \.complete),
                onDismiss: {
                    if !store.isFinished { CrashReporter.screenDidAppear("QuizViewController") }
                },
                content: { completeStore in
                    CompleteQuizView(store: completeStore)
                        .alert($store.scope(state: \.startFailureAlert, action: \.startFailureAlert))
                }
            )
    }
}
