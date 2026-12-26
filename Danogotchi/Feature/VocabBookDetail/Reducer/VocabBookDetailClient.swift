import ComposableArchitecture
import Domain
import Foundation

/// viewContext 저장소를 쓰므로 모두 메인에서 실행
@DependencyClient
public struct VocabBookDetailClient: Sendable {
    var fetchWords: @MainActor @Sendable (_ key: VocabBookKey, _ loaded: [Vocab]) async throws -> [LearningVocab]
    var isActive: @MainActor @Sendable (_ key: VocabBookKey) throws -> Bool?
    var setActive: @MainActor @Sendable (_ key: VocabBookKey, _ isActive: Bool, _ loaded: [Vocab]) async throws -> Void
    var toggleSave: @MainActor @Sendable (_ vocab: Vocab) throws -> Bool
    var delete: @MainActor @Sendable (_ vocab: Vocab) throws -> Void
    var reportError: @Sendable (_ error: Error) -> Void
}

extension VocabBookDetailClient: TestDependencyKey {
    public static let testValue = Self()
}

extension VocabBookDetailClient {
    public static func live(
        fetchBookVocabsUseCase: FetchBookVocabsUseCase,
        toggleSaveVocabUseCase: ToggleSaveVocabUseCase,
        deleteVocabUseCase: DeleteVocabUseCase,
        setActiveBookUseCase: SetActiveBookUseCase,
        isActiveBookUseCase: IsActiveBookUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            fetchWords: { try await fetchBookVocabsUseCase.execute(key: $0, loaded: $1) },
            isActive: { try isActiveBookUseCase.execute(key: $0) },
            setActive: { try await setActiveBookUseCase.execute(key: $0, isActive: $1, loaded: $2) },
            toggleSave: { try toggleSaveVocabUseCase.execute(vocab: $0) },
            delete: { try deleteVocabUseCase.execute(vocab: $0) },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    public var vocabBookDetailClient: VocabBookDetailClient {
        get { self[VocabBookDetailClient.self] }
        set { self[VocabBookDetailClient.self] = newValue }
    }
}
