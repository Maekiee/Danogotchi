import CoreData
import Foundation

@MainActor
final class DefaultVocabBookRepository {
    private let context: NSManagedObjectContext
    private let activeBookChangedBroadcaster = AsyncBroadcaster<Void>()

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    private func fetchBookEntity(id: UUID) throws -> VocabBookEntity? {
        let request = VocabBookEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1

        return try context.fetch(request).first
    }

    /// 조건에 맞는 단어장, createAt 순
    private func fetchBookEntities(_ predicate: NSPredicate? = nil, prefetchesVocabs: Bool = false) throws -> [VocabBookEntity] {
        let request = VocabBookEntity.fetchRequest()
        request.predicate = predicate
        request.relationshipKeyPathsForPrefetching = prefetchesVocabs ? ["vocabs"] : nil
        request.sortDescriptors = [
            NSSortDescriptor(key: "createAt", ascending: true)
        ]
        return try context.fetch(request)
    }
}

extension DefaultVocabBookRepository: VocabBookRepository {
    nonisolated var activeBookChanged: AsyncStream<Void> {
        activeBookChangedBroadcaster.stream()
    }

    func readActiveBooks() throws -> [VocabBook] {
        try DomainError.wrappingStorage {
            try fetchBookEntities(NSPredicate(format: "isActive == YES"), prefetchesVocabs: true).map { $0.toDomain() }
        }
    }

    func setActive(id: UUID, isActive: Bool) throws {
        try DomainError.wrappingStorage {
            guard let vocabBookEntity = try fetchBookEntity(id: id) else { throw PersistenceError.entityNotFound }
            vocabBookEntity.isActive = isActive

            try context.saveOrRollback()
        }
        activeBookChangedBroadcaster.send(())
    }

    func importBook(key: VocabBookKey, vocabs: [Vocab], isActive: Bool) throws -> VocabBook {
        let book = try DomainError.wrappingStorage {
            let vocabBookEntity = VocabBookEntity(context: context)
            vocabBookEntity.id = UUID()
            vocabBookEntity.title = key.topic.title
            vocabBookEntity.bookType = key.topic.rawValue
            vocabBookEntity.level = key.level?.rawValue
            vocabBookEntity.isActive = isActive
            vocabBookEntity.createAt = Date()

            for vocab in vocabs {
                let vocabEntity = VocabEntity(context: context)
                vocabEntity.apply(vocab)
                vocabBookEntity.addToVocabs(vocabEntity)
            }

            try context.saveOrRollback()
            return vocabBookEntity.toDomain()
        }
        CrashReporter.log("book: import")

        if isActive {
            activeBookChangedBroadcaster.send(())
        }
        return book
    }

    func readBookSummaries() throws -> [VocabBookSummary] {
        try DomainError.wrappingStorage { try fetchBookEntities().map { $0.toSummary() } }
    }

    func readAllBooks(bookType: BookTopic) throws -> [VocabBook] {
        try DomainError.wrappingStorage {
            try fetchBookEntities(NSPredicate(format: "bookType == %@", bookType.rawValue)).map { $0.toDomain() }
        }
    }

    func addVocab(_ vocab: Vocab, toBookId id: UUID) throws -> Vocab {
        try DomainError.wrappingStorage {
            guard let vocabBookEntity = try fetchBookEntity(id: id) else { throw PersistenceError.entityNotFound }
            if let sourceWordId = vocab.sourceWordId, let saved = try findVocab(inBookId: id, sourceWordId: sourceWordId) {
                return saved
            }

            let vocabEntity = VocabEntity(context: context)
            vocabEntity.apply(vocab)
            vocabBookEntity.addToVocabs(vocabEntity)

            try context.saveOrRollback()
            CrashReporter.log(vocab.sourceWordId == nil ? "vocab: add" : "vocab: save")

            return vocabEntity.toDomain()
        }
    }

    func fetchVocabs(inBookId id: UUID) throws -> [Vocab] {
        try DomainError.wrappingStorage {
            guard let vocabBookEntity = try fetchBookEntity(id: id) else { return [] }

            let vocabEntities = (vocabBookEntity.vocabs?.allObjects as? [VocabEntity]) ?? []

            return vocabEntities
                .map { $0.toDomain() }
                .sorted { $0.createAt < $1.createAt }
        }
    }

    func findVocab(inBookId id: UUID, sourceWordId: UUID) throws -> Vocab? {
        try DomainError.wrappingStorage {
            let request = VocabEntity.fetchRequest()
            request.predicate = NSPredicate(
                format: "vocabBook.id == %@ AND sourceWordId == %@",
                id as CVarArg, sourceWordId as CVarArg
            )
            request.fetchLimit = 1

            return try context.fetch(request).first?.toDomain()
        }
    }
}

// MARK: - 테스트 준비·확인용, 앱에서는 부르지 않음

extension DefaultVocabBookRepository {
    func createBook(title: String, bookType: BookTopic, level: VocabLevel?) throws -> VocabBook {
        let vocabBookEntity = VocabBookEntity(context: context)
        vocabBookEntity.id = UUID()
        vocabBookEntity.title = title
        vocabBookEntity.bookType = bookType.rawValue
        vocabBookEntity.level = level?.rawValue
        vocabBookEntity.createAt = Date()

        try context.saveOrRollback()

        return vocabBookEntity.toDomain()
    }

    func readAllBooks() throws -> [VocabBook] {
        try fetchBookEntities().map { $0.toDomain() }
    }

    func deleteBook(id: UUID) throws {
        guard let vocabBookEntity = try fetchBookEntity(id: id) else { throw PersistenceError.entityNotFound }
        let wasActive = vocabBookEntity.isActive
        context.delete(vocabBookEntity)
        try context.saveOrRollback()

        if wasActive {
            activeBookChangedBroadcaster.send(())
        }
    }
}
