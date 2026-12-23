import ComposableArchitecture
import Foundation
import OSLog

@Reducer
struct QuizFeature {
    @ObservableState
    struct State: Equatable {
        enum Phase: Equatable {
            case acceptingAnswer
            case unsavedAnswer(PendingAnswer)
            case answered
            case unsavedResult
            case completed
            case ended
        }

        struct PendingAnswer: Equatable {
            let word: Vocab
            let selectedIndex: Int
            let answer: QuizAnswer
        }

        let quizData: QuizData
        let session: QuizSession
        var index = 0
        var choices: [String] = []
        var correctIndex = 0
        var phase = Phase.acceptingAnswer
        var selectedIndex: Int?
        var correctCount = 0
        var earnedExperience = 0
        var incorrectWords: [Vocab] = []
        @Presents var alert: AlertState<Action.Alert>?

        init(quizData: QuizData) {
            @Dependency(\.uuid) var uuid
            @Dependency(\.date.now) var now
            self.quizData = quizData
            session = QuizSession(id: uuid(), startedAt: now, questionCount: quizData.words.count)
            makeChoices()
        }

        var word: Vocab? { quizData.words.indices.contains(index) ? quizData.words[index] : nil }
        var canAnswer: Bool { phase == .acceptingAnswer }
        var progress: Double { Double(index + 1) / Double(max(1, quizData.words.count)) }

        /// 오답 3개와 정답을 섞어 지금 문제의 보기를 만든다
        fileprivate mutating func makeChoices() {
            @Dependency(\.withRandomNumberGenerator) var withRandomNumberGenerator
            guard let word else { return }
            choices = withRandomNumberGenerator { [quizData] generator in
                var choices = quizData.allWord.filter { $0.id != word.id }
                    .shuffled(using: &generator).prefix(3).map(\.meaning)
                choices.append(word.meaning)
                return choices.shuffled(using: &generator)
            }
            correctIndex = choices.firstIndex(of: word.meaning) ?? 0
        }
    }

    enum Action {
        case choiceButtonTapped(Int)
        case recordResponse(Result<Int, Error>)
        case advance
        case commitResponse(Result<ExperienceGain, Error>)
        case closeButtonTapped
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        enum Alert: Equatable {
            case retryButtonTapped
            case endButtonTapped
        }

        @CasePathable
        enum Delegate: Equatable {
            case completed(QuizResult)
            case aborted
        }
    }

    private enum CancelID { case advance }

    @Dependency(\.quizClient) var client
    @Dependency(\.continuousClock) var clock
    @Dependency(\.uuid) var uuid
    @Dependency(\.date.now) var now

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .choiceButtonTapped(selected):
                guard state.phase == .acceptingAnswer, let word = state.word,
                      state.choices.indices.contains(selected) else { return .none }
                return save(State.PendingAnswer(
                    word: word,
                    selectedIndex: selected,
                    answer: QuizAnswer(id: uuid(), word: word, isCorrect: selected == state.correctIndex, createAt: now,
                                       session: state.session, questionIndex: state.index)
                ), in: &state)

            case let .recordResponse(.success(earned)):
                guard case let .unsavedAnswer(pending) = state.phase else { return .none }
                state.earnedExperience += earned
                if pending.answer.history.isCorrect {
                    state.correctCount += 1
                } else {
                    state.incorrectWords.append(pending.word)
                }
                state.phase = .answered
                state.selectedIndex = pending.selectedIndex
                return advanceAfterReveal()

            case let .recordResponse(.failure(error)):
                client.reportError(error)
                guard case .unsavedAnswer = state.phase else { return .none }
                state.alert = .saveFailure(isRetryable: Self.isRetryable(error))
                return .none

            case .advance:
                guard state.phase == .answered else { return .none }
                guard state.index + 1 < state.quizData.words.count else { return commit(&state) }
                state.phase = .acceptingAnswer
                state.index += 1
                state.selectedIndex = nil
                state.makeChoices()
                return .none

            case let .commitResponse(.success(experience)):
                guard state.phase == .unsavedResult else { return .none }
                state.phase = .completed
                let result = QuizResult(correct: state.correctCount, total: state.quizData.words.count,
                                        incorrectWords: state.incorrectWords, experience: experience)
                return .run { [client] send in
                    do {
                        try await client.refreshReminder()
                    } catch {
                        AppLogger.database.failure("학습 알림 갱신 실패", error)
                        client.reportError(error)
                    }
                    await send(.delegate(.completed(result)))
                }

            case let .commitResponse(.failure(error)):
                client.reportError(error)
                guard state.phase == .unsavedResult else { return .none }
                state.alert = .saveFailure(isRetryable: Self.isRetryable(error))
                return .none

            case .closeButtonTapped:
                guard state.phase == .acceptingAnswer || state.phase == .answered else { return .none }
                state.alert = .stopQuiz
                return .cancel(id: CancelID.advance)

            case .alert(.presented(.retryButtonTapped)):
                switch state.phase {
                case let .unsavedAnswer(pending): return save(pending, in: &state, after: .alertDismissal)
                case .unsavedResult: return commit(&state, after: .alertDismissal)
                default: return .none
                }

            case .alert(.presented(.endButtonTapped)):
                state.phase = .ended
                return .send(.delegate(.aborted))

            case .alert(.dismiss):
                return state.phase == .answered ? advanceAfterReveal() : .none

            case .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }

    /// 정오답을 1초 보여 준 뒤 진행, 저장 실패 알림과 겹치지 않게 중단을 묻는 동안은 멈춤
    private func advanceAfterReveal() -> Effect<Action> {
        .run { send in
            try await clock.sleep(for: .seconds(1))
            await send(.advance)
        }
        .cancellable(id: CancelID.advance, cancelInFlight: true)
    }

    private func save(_ pending: State.PendingAnswer, in state: inout State,
                      after delay: Duration? = nil) -> Effect<Action> {
        state.phase = .unsavedAnswer(pending)
        return .run { [client] send in
            if let delay { try await clock.sleep(for: delay) }
            await send(.recordResponse(Result { try await client.record(pending.answer) }))
        }
    }

    private func commit(_ state: inout State, after delay: Duration? = nil) -> Effect<Action> {
        state.phase = .unsavedResult
        return .run { [client, earned = state.earnedExperience, correct = state.correctCount,
                       total = state.quizData.words.count] send in
                if let delay { try await clock.sleep(for: delay) }
                await send(.commitResponse(Result { try await client.commit(earned, correct, total) }))
        }
    }

    /// 대상 부재·기록 충돌은 다시 해도 같아 재시도 불가
    private static func isRetryable(_ error: Error) -> Bool {
        !(error is PersistenceError || error is StudyStatsDataError)
    }
}

extension AlertState where Action == QuizFeature.Action.Alert {
    static var stopQuiz: Self {
        Self {
            TextState("학습 중단")
        } actions: {
            ButtonState(role: .cancel) { TextState("취소") }
            ButtonState(role: .destructive, action: .endButtonTapped) { TextState("확인") }
        } message: {
            TextState("정말로 학습을 중단하시겠습니까?")
        }
    }

    static func saveFailure(isRetryable: Bool) -> Self {
        Self {
            TextState("저장 실패")
        } actions: {
            if isRetryable {
                ButtonState(action: .retryButtonTapped) { TextState("재시도") }
            }
            ButtonState(role: .cancel, action: .endButtonTapped) { TextState("종료") }
        } message: {
            if isRetryable {
                TextState("학습 결과를 저장하지 못했어요. 다시 시도해주세요.")
            } else {
                TextState("학습 정보를 확인할 수 없어 결과를 저장할 수 없어요. 학습을 종료합니다.")
            }
        }
    }
}
