import Core
import CoreData
import Domain
import Foundation

@MainActor
public final class DefaultVocabRepository {
    private let context: NSManagedObjectContext

    public init(context: NSManagedObjectContext) {
        self.context = context
    }

    /// CoreData 단어 엔티티 조회
    private func fetchEntity(id: UUID) throws -> VocabEntity? {
        let request = VocabEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1

        return try context.fetch(request).first
    }
}

extension DefaultVocabRepository: VocabRepository {
    public func countAllVocabs() throws -> Int {
        try DomainError.wrappingStorage { try context.count(for: VocabEntity.fetchRequest()) }
    }

    public func updateVocab(id: UUID, word: String?, meaning: String?, partOfSpeech: PartOfSpeech?) throws {
        try DomainError.wrappingStorage {
            guard let vocabEntity = try fetchEntity(id: id) else { throw PersistenceError.entityNotFound }

            if let word {
                vocabEntity.word = word
            }

            if let meaning {
                vocabEntity.meaning = meaning
            }

            if let partOfSpeech {
                vocabEntity.partOfSpeech = partOfSpeech.rawValue
            }

            try context.saveOrRollback()
        }
    }

    public func deleteVocab(id: UUID) throws {
        try DomainError.wrappingStorage {
            guard let vocabEntity = try fetchEntity(id: id) else { throw PersistenceError.entityNotFound }

            context.delete(vocabEntity)
            try context.saveOrRollback()
        }
    }
}

// MARK: - 테스트 준비·확인용, 앱에서는 부르지 않음

extension DefaultVocabRepository {
    func createVocab(vocab: String, meaning: String) throws -> Vocab {
        let vocabEntity = VocabEntity(context: context)
        vocabEntity.id = UUID()
        vocabEntity.word = vocab
        vocabEntity.meaning = meaning
        vocabEntity.bookType = BookTopic.myBook.rawValue
        vocabEntity.createAt = Date()

        try context.saveOrRollback()

        return vocabEntity.toDomain()
    }

    func readAllVocab() throws -> [Vocab] {
        let request = VocabEntity.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(key: "createAt", ascending: true)
        ]

        return try context.fetch(request).map { $0.toDomain() }
    }

    func readVocab(id: UUID) throws -> Vocab? {
        try fetchEntity(id: id)?.toDomain()
    }
}
