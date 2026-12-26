import CoreData
@testable import Danogotchi
@testable import Domain
import Testing

@Suite(.tags(.integration))
@MainActor
final class DatabaseSeederTests {
    @Test func seedsOnlyEmptyMyBookAndIsIdempotent() throws {
        let context = makeInMemoryContext()

        try DatabaseSeeder.seedIfNeeded(context: context)
        try DatabaseSeeder.seedIfNeeded(context: context)

        let books = try DefaultVocabBookRepository(context: context).readAllBooks()
        #expect(books.map(\.bookType) == [.myBook])
        #expect(books.first?.isActive == false)
        #expect(try (context.count(for: VocabEntity.fetchRequest())) == 0)
    }

    @Test func existingBooksSkipSeeding() throws {
        let context = makeInMemoryContext()
        _ = try DefaultVocabBookRepository(context: context).createBook(title: "Travel", bookType: .travel, level: .a1)

        try DatabaseSeeder.seedIfNeeded(context: context)

        #expect(try (DefaultVocabBookRepository(context: context).readAllBooks().map(\.bookType)) == [.travel])
    }
}
