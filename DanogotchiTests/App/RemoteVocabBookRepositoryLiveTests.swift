@testable import Danogotchi
@testable import Domain
import Foundation
import Testing

/// 실제 Firestore 문서가 아직 DTO로 디코딩되는지 본다. 테스트 호스트 앱이 FirebaseApp을 구성해 둔다
@Suite(.enabled(if: ProcessInfo.processInfo.environment["LIVE_TESTS"] == "1", "LIVE_TESTS=1일 때만 실제 서버를 호출한다"), .tags(.live))
final class RemoteVocabBookRepositoryLiveTests {
    @Test func booksAndFirstBookVocabsDecode() async throws {
        let repository = DefaultRemoteVocabBookRepository()
        let books = try await repository.fetchBooks()
        let book = try #require(books.first, "단어장 목록이 비었거나 전부 디코딩에 실패했다")

        let vocabs = try await repository.fetchVocabs(key: book.key)
        #expect(!vocabs.isEmpty)
        #expect(vocabs.allSatisfy { !$0.word.isEmpty && !$0.meaning.isEmpty })
        #expect(vocabs.count == book.wordCount, "목록의 단어 수와 실제 단어 수가 다르다: \(book.key.id)")
    }
}
