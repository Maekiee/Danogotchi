@testable import Danogotchi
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
}
