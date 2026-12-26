#if DEBUG
    import ConcurrencyExtras
    import Domain
    import Foundation
    import IssueReporting

    @MainActor
    struct MockVocabRepository: VocabRepository {
        var countAllVocabsHandler: @MainActor @Sendable () throws -> Int = {
            reportIssue("VocabRepository.countAllVocabs is unimplemented")
            throw UnimplementedError()
        }

        var updateVocabHandler: @MainActor @Sendable (UUID, String?, String?, PartOfSpeech?) throws -> Void = { _, _, _, _ in
            reportIssue("VocabRepository.updateVocab is unimplemented")
            throw UnimplementedError()
        }

        var deleteVocabHandler: @MainActor @Sendable (UUID) throws -> Void = { _ in
            reportIssue("VocabRepository.deleteVocab is unimplemented")
            throw UnimplementedError()
        }

        let deleteVocabCalls = LockIsolated<[UUID]>([])

        func countAllVocabs() throws -> Int {
            try countAllVocabsHandler()
        }

        func updateVocab(id: UUID, word: String?, meaning: String?, partOfSpeech: PartOfSpeech?) throws {
            try updateVocabHandler(id, word, meaning, partOfSpeech)
        }

        func deleteVocab(id: UUID) throws {
            deleteVocabCalls.withValue { $0.append(id) }
            try deleteVocabHandler(id)
        }
    }
#endif
