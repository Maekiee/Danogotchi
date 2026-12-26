import Core
import CoreData
import Domain
import Foundation
import Util

@MainActor
public final class DefaultVocabBookRepository {
    private let context: NSManagedObjectContext
    private let activeBookChangedBroadcaster = AsyncBroadcaster<Void>()

    public init(context: NSManagedObjectContext) {
        self.context = context
    }

    private func fetchBookEntity(id: UUID) throws -> VocabBookEntity? {
        let request = VocabBookEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1

        return try context.fetch(request).first
    }

    /// createAt 순 단어장 조회 요청
    private static func booksRequest() -> NSFetchRequest<VocabBookEntity> {
        let request = VocabBookEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "createAt", ascending: true)]
        return request
    }
}

extension DefaultVocabBookRepository: VocabBookRepository {
    public nonisolated var activeBookChanged: AsyncStream<Void> {
        activeBookChangedBroadcaster.stream()
    }

    public func readActiveBooks() throws -> [VocabBook] {
        try DomainError.wrappingStorage {
            let request = Self.booksRequest()
            request.predicate = NSPredicate(format: "isActive == YES")
            request.relationshipKeyPathsForPrefetching = ["vocabs"]

            return try context.fetch(request).map { $0.toDomain() }
        }
    }

    public func setActive(id: UUID, isActive: Bool) throws {
        try DomainError.wrappingStorage {
            guard let vocabBookEntity = try fetchBookEntity(id: id) else { throw PersistenceError.entityNotFound }
            vocabBookEntity.isActive = isActive

            try context.saveOrRollback()
        }
        activeBookChangedBroadcaster.send(())
    }

    public func importBook(key: VocabBookKey, vocabs: [Vocab], isActive: Bool) throws -> VocabBook {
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

    public func readBookSummaries() throws -> [VocabBookSummary] {
        try DomainError.wrappingStorage { try context.fetch(Self.booksRequest()).map { $0.toSummary() } }
    }

    public func addVocab(_ vocab: Vocab, toBookId id: UUID) throws -> Vocab {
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

    public func fetchVocabs(inBookId id: UUID) throws -> [Vocab] {
        try DomainError.wrappingStorage {
            let request = VocabEntity.fetchRequest()
            request.predicate = NSPredicate(format: "vocabBook.id == %@", id as CVarArg)
            request.sortDescriptors = [NSSortDescriptor(key: "createAt", ascending: true)]

            return try context.fetch(request).map { $0.toDomain() }
        }
    }

    public func findVocab(inBookId id: UUID, sourceWordId: UUID) throws -> Vocab? {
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
        try context.fetch(Self.booksRequest()).map { $0.toDomain() }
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
