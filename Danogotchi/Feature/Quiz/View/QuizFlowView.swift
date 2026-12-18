import ComposableArchitecture
import SwiftUI

/// 퀴즈를 루트로, 학습 완료를 전체 화면으로 띄운다
struct QuizFlowView: View {
    @Bindable var store: StoreOf<QuizFlowFeature>

    var body: some View {
        QuizView(store: store.scope(state: \.quiz, action: \.quiz))
            .id(store.quiz.session.id)
            .alert($store.scope(state: \.stopAlert, action: \.stopAlert))
            .onChange(of: store.quiz.session.id) { CrashReporter.screenDidAppear("QuizViewController") }
            .fullScreenCover(item: $store.scope(state: \.complete, action: \.complete)) { completeStore in
                CompleteQuizView(store: completeStore)
                    .alert($store.scope(state: \.startFailureAlert, action: \.startFailureAlert))
            }
    }
}
