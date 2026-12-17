import ComposableArchitecture
import Foundation

/// viewContext 저장소를 쓰므로 모두 메인에서 실행
@DependencyClient
struct VocabBookDetailClient {
    /// 받아 둔 단어(loaded)가 있으면 서버를 다시 읽지 않는다
    var fetchWords: @MainActor @Sendable (_ key: VocabBookKey, _ loaded: [Vocab]) async throws -> [VocabDisplayInfo]
    /// 받지 않은 단어장이면 nil
    var isActive: @MainActor @Sendable (_ key: VocabBookKey) throws -> Bool?
    var setActive: @MainActor @Sendable (_ key: VocabBookKey, _ isActive: Bool, _ loaded: [Vocab]) async throws -> Void
    /// 바꾼 뒤의 저장 여부를 돌려준다
    var toggleSave: @MainActor @Sendable (_ vocab: Vocab) throws -> Bool
    var delete: @MainActor @Sendable (_ vocab: Vocab) throws -> Void
    var reportError: @Sendable (_ error: Error) -> Void
}

extension VocabBookDetailClient: TestDependencyKey {
    static let testValue = Self()
}

extension VocabBookDetailClient {
    static func live(
        fetchVocabsUseCase: FetchVocabsUseCase,
        toggleSaveVocabUseCase: ToggleSaveVocabUseCase,
        deleteVocabUseCase: DeleteVocabUseCase,
        setActiveBookUseCase: SetActiveBookUseCase,
        isActiveBookUseCase: IsActiveBookUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            fetchWords: { try await fetchVocabsUseCase.execute(key: $0, loaded: $1) },
            isActive: { try isActiveBookUseCase.execute(key: $0) },
            setActive: { try await setActiveBookUseCase.execute(key: $0, isActive: $1, loaded: $2) },
            toggleSave: { try toggleSaveVocabUseCase.execute(vocab: $0) },
            delete: { try deleteVocabUseCase.execute(vocab: $0) },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    var vocabBookDetailClient: VocabBookDetailClient {
        get { self[VocabBookDetailClient.self] }
        set { self[VocabBookDetailClient.self] = newValue }
    }
}
