import Foundation
import XCTest
@testable import Danogotchi

/// 실제 Firestore 문서가 아직 DTO로 디코딩되는지 본다. 테스트 호스트 앱이 FirebaseApp을 구성해 둔다
/// 실행: TEST_RUNNER_LIVE_TESTS=1 xcodebuild … test -only-testing:DanogotchiTests/FirestoreVocabBookRepositoryLiveTests
final class FirestoreVocabBookRepositoryLiveTests: XCTestCase {
    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["LIVE_TESTS"] == "1", "LIVE_TESTS=1일 때만 실제 서버를 호출한다")
    }

    func test_live_booksAndFirstBookVocabsDecode() async throws {
        let repository = FirestoreVocabBookRepository()
        // 깨진 문서는 조용히 건너뛰므로 1권 이상 디코딩되는지만 본다
        let books = try await repository.fetchBooks()
        let book = try XCTUnwrap(books.first, "단어장 목록이 비었거나 전부 디코딩에 실패했다")

        let vocabs = try await repository.fetchVocabs(key: book.key)
        XCTAssertFalse(vocabs.isEmpty)
        XCTAssertTrue(vocabs.allSatisfy { !$0.word.isEmpty && !$0.meaning.isEmpty })
        XCTAssertEqual(vocabs.count, book.wordCount, "목록의 단어 수와 실제 단어 수가 다르다: \(book.key.id)")
    }
}
