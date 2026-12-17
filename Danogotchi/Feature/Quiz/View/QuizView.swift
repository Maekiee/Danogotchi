import ComposableArchitecture
import SwiftUI

struct QuizView: View {
    @Bindable var store: StoreOf<QuizFeature>

    var body: some View {
        VStack(spacing: 0) {
            Text(store.progressTitle)
                .font(AppFont.scaled(.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(AppColor.textPrimary)
                .accessibilityIdentifier("quiz.progressTitle")
                .frame(maxWidth: .infinity)
                // 닫기 버튼은 안전 영역 위쪽에 붙고 제목은 12 아래에서 시작한다
                .overlay(alignment: .topLeading) {
                    closeButton.alignmentGuide(.top) { $0[.top] + AppSpacing.space12 }
                }
                .padding(.top, AppSpacing.space12)

            CustomProgressView(progress: store.progress)
                .frame(height: 12)
                .padding(.horizontal, AppSpacing.space24)
                .padding(.top, AppSpacing.space16)

            ScrollView {
                VStack(spacing: 0) {
                    QuizQuestionCard(text: store.word?.word ?? "")
                        .frame(minHeight: 160)
                        .padding(.horizontal, AppSpacing.space20)
                        .padding(.top, AppSpacing.space16)

                    VStack(spacing: AppSpacing.space12) {
                        ForEach(Array(store.choices.enumerated()), id: \.offset) { index, title in
                            ChoiceButton(title: title, style: style(at: index)) {
                                store.send(.choiceTapped(index))
                            }
                            .accessibilityIdentifier("quiz.choice.\(index)")
                        }
                    }
                    .disabled(!store.canAnswer)
                    .padding(.horizontal, AppSpacing.space24)
                    .padding(.top, 48)
                    .padding(.bottom, AppSpacing.space24)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            // 다음 문제는 맨 위에서 다시 보여 준다
            .id(store.word?.id)
        }
        .background(AppColor.background)
        .onAppear {
            CrashReporter.log("quiz: start")
            CrashReporter.screenDidAppear("QuizViewController")
        }
        .alert($store.scope(state: \.alert, action: \.alert))
    }

    private var closeButton: some View {
        Button {
            store.send(.closeButtonTapped)
        } label: {
            Image(systemName: "xmark")
                .imageScale(.large)
                .frame(width: 44, height: 44)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .tint(AppColor.textPrimary)
        .accessibilityIdentifier("quiz.close")
        .padding(.leading, AppSpacing.space12)
    }

    /// 고른 보기는 정오답 색, 틀렸으면 정답 보기도 함께 표시
    private func style(at index: Int) -> ChoiceButton.Style {
        guard let selected = store.selectedIndex else { return .idle }
        if index == store.correctIndex { return .correct }
        return index == selected ? .wrong : .idle
    }
}

#if DEBUG
    #Preview("QuizView") {
        let words = (1...4).map { index in
            Vocab(id: UUID(), word: "word\(index)", meaning: "뜻 \(index)", bookType: .travel,
                  level: nil, partOfSpeech: .noun, sourceWordId: nil, createAt: Date())
        }
        QuizView(store: Store(initialState: QuizFeature.State(quizData: QuizData(words: words, allWord: words))) {
            QuizFeature()
        } withDependencies: {
            $0.quizClient.record = { _ in 20 }
            $0.quizClient.commit = { earned, _, _ in ExperienceGain(earned: earned, perfectBonus: 0) }
            $0.quizClient.refreshReminder = {}
            $0.quizClient.reportError = { _ in }
        })
    }
#endif
