import ComposableArchitecture
import Domain
import Foundation

/// viewContext 저장소와 발음 합성기를 쓰므로 모두 메인에서 실행
@DependencyClient
public struct ExploreVocabClient: Sendable {
    var fetchActive: @MainActor @Sendable () async throws -> [LearningVocab]
    var activeBookChanges: @MainActor @Sendable () -> AsyncStream<Void> = { .finished }
    var startQuiz: @MainActor @Sendable () async throws -> StartQuizResult
    var toggleSave: @MainActor @Sendable (_ vocab: Vocab) throws -> Bool
    var themeImageFileURLs: @MainActor @Sendable () -> AsyncStream<URL?> = { .finished }
    var speak: @MainActor @Sendable (_ text: String) -> Void
    var speakingTexts: @MainActor @Sendable () -> AsyncStream<String?> = { .finished }
    var reportError: @Sendable (Error) -> Void
}

extension ExploreVocabClient: TestDependencyKey {
    public static let testValue = Self()
}

extension ExploreVocabClient {
    public static func live(
        fetchActiveVocabsUseCase: FetchActiveVocabsUseCase,
        observeActiveBookUseCase: ObserveActiveBookUseCase,
        startQuizUseCase: StartQuizUseCase,
        toggleSaveVocabUseCase: ToggleSaveVocabUseCase,
        observeThemeUseCase: ObserveThemeUseCase,
        speakTextUseCase: SpeakTextUseCase,
        observeSpeakingTextUseCase: ObserveSpeakingTextUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            fetchActive: { try await fetchActiveVocabsUseCase.execute() },
            activeBookChanges: { observeActiveBookUseCase.execute() },
            startQuiz: { try await startQuizUseCase.execute() },
            toggleSave: { try toggleSaveVocabUseCase.execute(vocab: $0) },
            themeImageFileURLs: { observeThemeUseCase.execute() },
            speak: { speakTextUseCase.execute(text: $0) },
            speakingTexts: { observeSpeakingTextUseCase.execute() },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    public var exploreVocabClient: ExploreVocabClient {
        get { self[ExploreVocabClient.self] }
        set { self[ExploreVocabClient.self] = newValue }
    }
}
