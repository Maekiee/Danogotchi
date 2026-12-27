import ComposableArchitecture
import Domain
import FeatureSupport
import Foundation

/// 단어 둘러보기: 학습중 단어 카드, 저장, 발음, 학습 시작, 배경 테마
@Reducer
struct ExploreVocabFeature {
    /// 이 화면에서 여는 다른 흐름
    enum Menu {
        case library
        case setting
        case calendar
        case pet
    }

    @ObservableState
    struct State: Equatable {
        enum StartQuizStatus: Equatable { case idle, starting }

        var items: [LearningVocab] = []
        var themeImageFileURL: URL?
        var speakingText: String?
        var startQuizStatus = StartQuizStatus.idle
        @Presents var alert: AlertState<Never>?
    }

    enum Action {
        case task
        case refresh
        case itemsResponse(Result<[LearningVocab], Error>)
        case themeChanged(URL?)
        case speakingTextChanged(String?)
        case saveButtonTapped(LearningVocab)
        case saveResponse(Vocab.ID, Result<Bool, Error>)
        case speakButtonTapped(String)
        case startLearningButtonTapped
        case startQuizResponse(Result<StartQuizResult, Error>)
        case menuButtonTapped(Menu)
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        enum Delegate: Equatable {
            case menuTapped(Menu)
            case quizStarted(QuizData)
        }
    }

    private enum CancelID { case refresh }

    @Dependency(\.exploreVocabClient) var client
    @Dependency(\.withRandomNumberGenerator) var withRandomNumberGenerator

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .task:
                return .merge(
                    .run { [client] send in
                        for await _ in await client.activeBookChanges() {
                            await send(.refresh)
                        }
                    },
                    .run { [client] send in
                        for await url in await client.themeImageFileURLs() {
                            await send(.themeChanged(url))
                        }
                    },
                    .run { [client] send in
                        for await text in await client.speakingTexts() {
                            await send(.speakingTextChanged(text))
                        }
                    }
                )

            case .refresh:
                return .run { [client] send in
                    await send(.itemsResponse(Result { try await client.fetchActive() }))
                }
                .cancellable(id: CancelID.refresh, cancelInFlight: true)

            case let .itemsResponse(.success(items)):
                state.items = shuffled(items, keeping: state.items)
                return .none

            case let .itemsResponse(.failure(error)):
                client.reportError(error)
                state.alert = .notice(TextState("단어를 불러오지 못했어요. 다시 시도해주세요."))
                return .none

            case let .themeChanged(url):
                state.themeImageFileURL = url
                return .none

            case let .speakingTextChanged(text):
                state.speakingText = text
                return .none

            case let .saveButtonTapped(item):
                return .run { [client] send in
                    await send(.saveResponse(item.word.id, Result { try await client.toggleSave(item.word) }))
                }

            case let .saveResponse(id, .success(isSaved)):
                guard let index = state.items.firstIndex(where: { $0.word.id == id }) else { return .none }
                state.items[index].isSaved = isSaved
                return .none

            case let .saveResponse(_, .failure(error)):
                client.reportError(error)
                state.alert = .notice(TextState("저장하지 못했어요. 다시 시도해주세요."))
                return .none

            case let .speakButtonTapped(text):
                return .run { [client] _ in await client.speak(text) }

            case .startLearningButtonTapped:
                guard state.startQuizStatus == .idle else { return .none }
                state.startQuizStatus = .starting
                return .run { [client] send in
                    await send(.startQuizResponse(Result { try await client.startQuiz() }))
                }

            case let .startQuizResponse(result):
                state.startQuizStatus = .idle
                switch result {
                case let .success(.success(quizData)):
                    return .send(.delegate(.quizStarted(quizData)))
                case .success(.noWords):
                    state.alert = .notice(TextState("학습할 단어가 없습니다."))
                case .success(.notEnoughWords):
                    state.alert = .notice(TextState("최소 4개 이상의 단어가 필요합니다."))
                case let .failure(error):
                    client.reportError(error)
                    state.alert = .notice(TextState("학습을 시작하지 못했어요. 다시 시도해주세요."))
                }
                return .none

            case let .menuButtonTapped(menu):
                guard state.startQuizStatus == .idle else { return .none }
                return .send(.delegate(.menuTapped(menu)))

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }

    /// 단어 무작위 섞기, 단어 구성이 같으면 기존 순서 유지
    private func shuffled(_ items: [LearningVocab], keeping current: [LearningVocab]) -> [LearningVocab] {
        if current.count == items.count {
            let itemsByID = Dictionary(uniqueKeysWithValues: items.map { ($0.word.id, $0) })
            let kept = current.compactMap { itemsByID[$0.word.id] }
            if kept.count == items.count { return kept }
        }
        return withRandomNumberGenerator { items.shuffled(using: &$0) }
    }
}
