import ComposableArchitecture
import SwiftUI

struct CompleteQuizView: View {
    let store: StoreOf<CompleteQuizFeature>

    var body: some View {
        ViewThatFits(in: .vertical) {
            CompleteQuizContent(store: store)
            ScrollView { CompleteQuizContent(store: store) }
                .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity)
        .background(AppColor.background)
        .onAppear {
            CrashReporter.log("quiz: complete")
            CrashReporter.screenDidAppear("CompleteQuizViewController")
        }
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
