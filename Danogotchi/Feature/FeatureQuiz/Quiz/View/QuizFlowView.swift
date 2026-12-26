import ComposableArchitecture
import Domain
import SwiftUI

/// 퀴즈를 루트로, 학습 완료를 전체 화면으로 띄운다
public struct QuizFlowView: View {
    @Bindable var store: StoreOf<QuizFlowFeature>

    public init(store: StoreOf<QuizFlowFeature>) {
        self.store = store
    }

    public var body: some View {
        QuizView(store: store.scope(\.quiz, action: \.quiz))
            .id(store.quiz.session.id)
            .fullScreenCover(item: $store.scope(\.$complete, action: \.complete)) { completeStore in
                CompleteQuizView(store: completeStore)
                    .alert($store.scope(\.$startFailureAlert, action: \.startFailureAlert))
            }
    }
}
