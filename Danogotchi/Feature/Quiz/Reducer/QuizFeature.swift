import ComposableArchitecture
import Foundation
import OSLog

@Reducer
struct QuizFeature {
    @ObservableState
    struct State: Equatable {
        enum Phase: Equatable {
            case acceptingAnswer
            /// 저장 중이거나 저장에 실패한 답
            case answerFailed(PendingAnswer)
            case answered
            /// 결과 저장 중이거나 저장에 실패함
            case commitFailed
            case completed
            case ended
        }

        struct PendingAnswer: Equatable {
            let word: Vocab
            let result: AnswerResult
            let answer: QuizAnswer
        }

        struct AnswerResult: Equatable {
            let isCorrect: Bool
            let selectedIndex: Int
            let correctIndex: Int
        }

        let quizData: QuizData
        let session: QuizSession
        var index = 0
        var choices: [String] = []
        var correctIndex = 0
        var phase = Phase.acceptingAnswer
        var answerResult: AnswerResult?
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
        var progressTitle: String { "\(index + 1) / \(quizData.words.count)" }
        var progress: Double { Double(index + 1) / Double(max(1, quizData.words.count)) }

        /// 오답 3개와 정답을 섞어 지금 문제의 보기를 만든다
        fileprivate mutating func makeChoices() {
            @Dependency(\.withRandomNumberGenerator) var withRandomNumberGenerator
            guard let word else { return }
            choices = withRandomNumberGenerator { generator in
                var choices = quizData.allWord.filter { $0.id != word.id }
                    .shuffled(using: &generator).prefix(3).map(\.meaning)
                choices.append(word.meaning)
                return choices.shuffled(using: &generator)
            }
            correctIndex = choices.firstIndex(of: word.meaning) ?? 0
        }
    }

    enum Action {
        case choiceTapped(Int)
        case recordResponse(Result<Int, Error>)
        case advance
        case commitResponse(Result<ExperienceGain, Error>)
        case closeButtonTapped
        case alert(PresentationAction<Alert>)
        case delegate(Delegate)

        enum Alert: Equatable {
            case retryTapped
            case endTapped
        }

        @CasePathable
        enum Delegate: Equatable {
            case completed(QuizResult)
            case closeTapped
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
            case let .choiceTapped(selected):
                guard state.phase == .acceptingAnswer, let word = state.word,
                      state.choices.indices.contains(selected) else { return .none }
                let isCorrect = selected == state.correctIndex
                return save(State.PendingAnswer(
                    word: word,
                    result: State.AnswerResult(isCorrect: isCorrect, selectedIndex: selected, correctIndex: state.correctIndex),
                    answer: QuizAnswer(id: uuid(), word: word, isCorrect: isCorrect, createAt: now,
                                       session: state.session, questionIndex: state.index)
                ), in: &state)

            case let .recordResponse(.success(earned)):
                guard case let .answerFailed(pending) = state.phase else { return .none }
                state.earnedExperience += earned
                if pending.result.isCorrect {
                    state.correctCount += 1
                } else {
                    state.incorrectWords.append(pending.word)
                }
                state.phase = .answered
                state.answerResult = pending.result
                return .run { send in
                    try await clock.sleep(for: .seconds(1))
                    await send(.advance)
                }
                .cancellable(id: CancelID.advance, cancelInFlight: true)

            case let .recordResponse(.failure(error)):
                guard case .answerFailed = state.phase else { return .none }
                state.alert = .saveFailure(isRetryable: Self.isRetryable(error))
                return .none

            case .advance:
                guard state.phase == .answered else { return .none }
                guard state.index + 1 < state.quizData.words.count else { return commit(&state) }
                state.phase = .acceptingAnswer
                state.index += 1
                state.answerResult = nil
                state.makeChoices()
                return .none

            case let .commitResponse(.success(experience)):
                guard state.phase == .commitFailed else { return .none }
                state.phase = .completed
                let result = QuizResult(correct: state.correctCount, total: state.quizData.words.count,
                                        incorrectWords: state.incorrectWords, experience: experience)
                return .run { [client] send in
                    do {
                        try await client.refreshReminder()
                    } catch {
                        AppLogger.database.error("학습 알림 갱신 실패: \(String(describing: error), privacy: .public)")
                        client.reportError(error)
                    }
                    await send(.delegate(.completed(result)))
                }

            case let .commitResponse(.failure(error)):
                guard state.phase == .commitFailed else { return .none }
                state.alert = .saveFailure(isRetryable: Self.isRetryable(error))
                return .none

            case .closeButtonTapped:
                return .send(.delegate(.closeTapped))

            case .alert(.presented(.retryTapped)):
                switch state.phase {
                case let .answerFailed(pending): return save(pending, in: &state)
                case .commitFailed: return commit(&state)
                default: return .none
                }

            case .alert(.presented(.endTapped)):
                state.phase = .ended
                return .merge(.cancel(id: CancelID.advance), .send(.delegate(.aborted)))

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }

    private func save(_ pending: State.PendingAnswer, in state: inout State) -> Effect<Action> {
        state.phase = .answerFailed(pending)
        return .run { [client] send in
            await send(.recordResponse(Result { try await client.record(pending.answer) }))
        }
    }

    private func commit(_ state: inout State) -> Effect<Action> {
        state.phase = .commitFailed
        return .run { [client, earned = state.earnedExperience, correct = state.correctCount,
                       total = state.quizData.words.count] send in
                await send(.commitResponse(Result { try await client.commit(earned, correct, total) }))
        }
    }

    /// 대상 부재·기록 충돌은 다시 해도 같아 재시도 불가
    private static func isRetryable(_ error: Error) -> Bool {
        !(error is PersistenceError || error is StudyStatsDataError)
    }
}

extension AlertState where Action == QuizFeature.Action.Alert {
    static func saveFailure(isRetryable: Bool) -> Self {
        Self {
            TextState("저장 실패")
        } actions: {
            if isRetryable {
                ButtonState(action: .retryTapped) { TextState("재시도") }
            }
            ButtonState(role: .cancel, action: .endTapped) { TextState("종료") }
        } message: {
            if isRetryable {
                TextState("학습 결과를 저장하지 못했어요. 다시 시도해주세요.")
            } else {
                TextState("학습 정보를 확인할 수 없어 결과를 저장할 수 없어요. 학습을 종료합니다.")
            }
        }
    }
}
