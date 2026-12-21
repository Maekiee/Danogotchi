import ComposableArchitecture
import Foundation

/// viewContext 저장소를 쓰므로 메인에서 실행
@DependencyClient
struct AddVocabClient {
    var add: @MainActor @Sendable (_ word: String, _ meaning: String, _ partOfSpeech: PartOfSpeech) throws -> Void
    var update: @MainActor @Sendable (
        _ id: UUID, _ word: String, _ meaning: String, _ partOfSpeech: PartOfSpeech
    ) throws -> Void
}

extension AddVocabClient: TestDependencyKey {
    static let testValue = Self()
}

extension AddVocabClient {
    static func live(addVocabUseCase: AddVocabUseCase, updateVocabUseCase: UpdateVocabUseCase) -> Self {
        Self(
            add: { _ = try addVocabUseCase.execute(word: $0, meaning: $1, partOfSpeech: $2) },
            update: { try updateVocabUseCase.execute(id: $0, word: $1, meaning: $2, partOfSpeech: $3) }
        )
    }
}

extension DependencyValues {
    var addVocabClient: AddVocabClient {
        get { self[AddVocabClient.self] }
        set { self[AddVocabClient.self] = newValue }
    }
}
