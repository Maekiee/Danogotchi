import Foundation

@MainActor
protocol VocabBookRepository: Sendable {
    nonisolated var activeBookChanged: AsyncStream<Void> { get }
    func readActiveBooks() throws -> [VocabBook]
    /// 단어장별 학습중 여부 변경, 꺼도 단어 유지
    func setActive(id: UUID, isActive: Bool) throws
    /// 서버 단어장을 단어 id 그대로 한 번에 저장
    func importBook(key: VocabBookKey, vocabs: [Vocab], isActive: Bool) throws -> VocabBook
    func createBook(title: String, bookType: BookTopic, level: VocabLevel?) throws -> VocabBook
    /// 단어를 읽지 않는 단어장 목록, createAt 순
    func readBookSummaries() throws -> [VocabBookSummary]
    func readAllBooks() throws -> [VocabBook]
    func readAllBooks(bookType: BookTopic) throws -> [VocabBook]
    func readBook(id: UUID) throws -> VocabBook?
    func updateBook(id: UUID, title: String) throws
    func deleteBook(id: UUID) throws
    func addVocab(
        bookId: UUID,
        word: String,
        meaning: String,
        bookType: BookTopic,
        level: VocabLevel?,
        partOfSpeech: PartOfSpeech?
    ) throws -> Vocab
    /// 추천 단어 추가, 이미 있으면 기존 단어 반환
    func addVocab(bookId: UUID, from vocab: Vocab) throws -> Vocab
    func fetchVocabs(inBookId id: UUID) throws -> [Vocab]
    func findVocab(inBookId id: UUID, sourceWordId: UUID) throws -> Vocab?
}

extension VocabBookRepository {
    /// 주제·레벨이 같으면 같은 단어장으로 조회
    func readBookSummary(key: VocabBookKey) throws -> VocabBookSummary? {
        try readBookSummaries().first { $0.key == key }
    }
}
