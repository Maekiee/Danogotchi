import ComposableArchitecture
import Foundation

/// viewContext 저장소와 발음 합성기를 쓰므로 모두 메인에서 실행
@DependencyClient
struct ExploreVocabClient {
    /// 학습중 단어장의 전체 단어, 없으면 빈 배열
    var fetchActive: @MainActor @Sendable () async throws -> [VocabDisplayInfo]
    var activeBookChanges: @MainActor @Sendable () -> AsyncStream<Void> = { .finished }
    var startQuiz: @MainActor @Sendable () async throws -> StartQuizResult
    /// 저장되면 true
    var toggleSave: @MainActor @Sendable (_ vocab: Vocab) throws -> Bool
    /// 배경 이미지 파일 URL과 변경분, 저장된 이미지가 없으면 nil
    var themeImageFileURLs: @MainActor @Sendable () -> AsyncStream<URL?> = { .finished }
    var speak: @MainActor @Sendable (_ text: String) -> Void
    /// 지금 발음 중인 글자와 변경분, 없으면 nil
    var speakingTexts: @MainActor @Sendable () -> AsyncStream<String?> = { .finished }
    var reportError: @Sendable (Error) -> Void
}

extension ExploreVocabClient: TestDependencyKey {
    static let testValue = Self()
}

extension ExploreVocabClient {
    static func live(
        fetchVocabsUseCase: FetchVocabsUseCase,
        startQuizUseCase: StartQuizUseCase,
        toggleSaveVocabUseCase: ToggleSaveVocabUseCase,
        observeThemeUseCase: ObserveThemeUseCase,
        speechSynthesizer: SpeechSynthesizing,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            fetchActive: { try await fetchVocabsUseCase.executeActive() },
            activeBookChanges: { fetchVocabsUseCase.activeBookChanged },
            startQuiz: { try await startQuizUseCase.execute() },
            toggleSave: { try toggleSaveVocabUseCase.execute(vocab: $0) },
            themeImageFileURLs: { observeThemeUseCase.execute() },
            speak: { speechSynthesizer.speak($0) },
            speakingTexts: { speechSynthesizer.speakingText },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    var exploreVocabClient: ExploreVocabClient {
        get { self[ExploreVocabClient.self] }
        set { self[ExploreVocabClient.self] = newValue }
    }
}
