import ComposableArchitecture
import Domain
import Foundation

/// viewContext 저장소를 쓰므로 메인에서 실행
@DependencyClient
public struct AddVocabClient: Sendable {
    var add: @MainActor @Sendable (_ word: String, _ meaning: String, _ partOfSpeech: PartOfSpeech) throws -> Void
    var update: @MainActor @Sendable (
        _ id: UUID, _ word: String, _ meaning: String, _ partOfSpeech: PartOfSpeech
    ) throws -> Void
    var reportError: @Sendable (_ error: Error) -> Void
}

extension AddVocabClient: TestDependencyKey {
    public static let testValue = Self()
}

extension AddVocabClient {
    public static func live(
        addVocabUseCase: AddVocabUseCase,
        updateVocabUseCase: UpdateVocabUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            add: { _ = try addVocabUseCase.execute(word: $0, meaning: $1, partOfSpeech: $2) },
            update: { try updateVocabUseCase.execute(id: $0, word: $1, meaning: $2, partOfSpeech: $3) },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    public var addVocabClient: AddVocabClient {
        get { self[AddVocabClient.self] }
        set { self[AddVocabClient.self] = newValue }
    }
}
