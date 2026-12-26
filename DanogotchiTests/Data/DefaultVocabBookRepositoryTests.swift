@testable import Danogotchi
@testable import Domain
import Foundation
import Testing

@Suite(.tags(.integration))
@MainActor
final class DefaultVocabBookRepositoryTests {
    @Test func readBookSummariesReturnsKeyAndActiveStateInCreationOrder() throws {
        let books = DefaultVocabBookRepository(context: makeInMemoryContext())
        let myBook = try books.createBook(title: "my", bookType: .myBook, level: nil)
        let travel = try books.importBook(key: travelA1, vocabs: makeServerVocabs(travelA1, words: ["airport"]), isActive: true)

        let summaries = try books.readBookSummaries()

        #expect(summaries.map(\.id) == [myBook.id, travel.id])
        #expect(summaries.map(\.key) == [VocabBookKey(topic: .myBook, level: nil), travelA1])
        #expect(summaries.map(\.isActive) == [false, true])
    }

    @Test func importBookUsesTopicTitleLikeExistingInstalls() throws {
        let books = DefaultVocabBookRepository(context: makeInMemoryContext())

        let travel = try books.importBook(key: travelA1, vocabs: [], isActive: false)

        #expect(travel.title == "Travel")
    }

    @Test func activeStateTogglesIndependentlyAndPublishesChange() async throws {
        let books = DefaultVocabBookRepository(context: makeInMemoryContext())
        let travel = try books.createBook(title: "travel", bookType: .travel, level: .a1)
        let emotion = try books.createBook(title: "emotion", bookType: .emotion, level: .a1)
        var changes = books.activeBookChanged.makeAsyncIterator()

        try books.setActive(id: travel.id, isActive: true)
        let received: Void? = await changes.next()
        #expect(received != nil)

        try books.setActive(id: emotion.id, isActive: true)
        #expect(try books.readActiveBooks().map(\.id) == [travel.id, emotion.id])

        try books.setActive(id: travel.id, isActive: false)
        #expect(try books.readActiveBooks().map(\.id) == [emotion.id])
    }
}
