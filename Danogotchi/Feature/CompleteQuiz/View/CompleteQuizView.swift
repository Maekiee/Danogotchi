import ComposableArchitecture
import SwiftUI

struct CompleteQuizView: View {
    let store: StoreOf<CompleteQuizFeature>

    var body: some View {
        // 글자가 커서 한 화면에 안 들어가면 스크롤한다
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
                .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity)
        .background(AppColor.background)
        .onAppear {
            CrashReporter.log("quiz: complete")
            CrashReporter.screenDidAppear("CompleteQuizViewController")
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            Text("학습 완료!")
                .font(AppFont.display)
                .foregroundStyle(AppColor.textPrimary)
                .accessibilityIdentifier("completeQuiz.title")
                .padding(.top, AppSpacing.space32)

            QuizResultCard(
                scoreText: store.scoreText, summaryText: store.summaryText,
                correctText: store.correctCountText, incorrectText: store.incorrectCountText,
                experienceText: store.experienceText
            )
            .padding(.top, AppSpacing.space32)

            Spacer(minLength: AppSpacing.space32)

            VStack(spacing: AppSpacing.space12) {
                Button("계속 학습하기") { store.send(.primaryButtonTapped) }
                    .buttonStyle(CompleteActionButtonStyle(kind: .primary))
                    .accessibilityIdentifier("completeQuiz.primary")
                Button(store.secondaryTitle) { store.send(.secondaryButtonTapped) }
                    .buttonStyle(CompleteActionButtonStyle(kind: .secondary))
                    .accessibilityIdentifier("completeQuiz.secondary")
                if store.hasIncorrectWords {
                    Button("학습 끝내기") { store.send(.endLearningButtonTapped) }
                        .buttonStyle(CompleteActionButtonStyle(kind: .text))
                        .accessibilityIdentifier("completeQuiz.endLearning")
                }
            }
        }
        .padding(.horizontal, AppSpacing.space24)
        .padding(.bottom, AppSpacing.space24)
    }
}

#if DEBUG
    #Preview("CompleteQuizView") {
        CompleteQuizView(store: Store(initialState: CompleteQuizFeature.State(result: QuizResult(
            correct: 4, total: 4, incorrectWords: [], experience: ExperienceGain(earned: 80, perfectBonus: 4)
        ))) {
            CompleteQuizFeature()
        })
    }
#endif
