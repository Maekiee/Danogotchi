import CoreData
@testable import Danogotchi
import Foundation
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
        // 기존 설치본 — 추천 단어장이 이미 있으면 나의 단어장을 다시 만들지 않는다
        _ = try DefaultVocabBookRepository(context: context).createBook(title: "Travel", bookType: .travel, level: .a1)

        try DatabaseSeeder.seedIfNeeded(context: context)

        #expect(try (DefaultVocabBookRepository(context: context).readAllBooks().map(\.bookType)) == [.travel])
    }
}
