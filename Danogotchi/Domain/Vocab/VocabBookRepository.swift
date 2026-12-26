import Foundation

@MainActor
public protocol VocabBookRepository: Sendable {
    nonisolated var activeBookChanged: AsyncStream<Void> { get }
    func readActiveBooks() throws -> [VocabBook]
    /// 단어장별 학습중 여부 변경, 꺼도 단어 유지
    func setActive(id: UUID, isActive: Bool) throws
    /// 서버 단어장을 단어 id 그대로 한 번에 저장
    func importBook(key: VocabBookKey, vocabs: [Vocab], isActive: Bool) throws -> VocabBook
    /// 단어를 읽지 않는 단어장 목록, createAt 순
    func readBookSummaries() throws -> [VocabBookSummary]
    /// 단어 추가, 같은 원본의 단어가 이미 있으면 기존 단어 반환
    func addVocab(_ vocab: Vocab, toBookId id: UUID) throws -> Vocab
    func fetchVocabs(inBookId id: UUID) throws -> [Vocab]
    func findVocab(inBookId id: UUID, sourceWordId: UUID) throws -> Vocab?
}

extension VocabBookRepository {
    /// 주제·레벨이 같으면 같은 단어장으로 조회
    func readBookSummary(key: VocabBookKey) throws -> VocabBookSummary? {
        try readBookSummaries().first { $0.key == key }
    }

    func myBook() throws -> VocabBookSummary? {
        try readBookSummary(key: VocabBookKey(topic: .myBook, level: nil))
    }

    /// 나의 단어장에 복사된 단어들의 원본 id 집합
    func savedSourceIDs() throws -> Set<UUID> {
        guard let myBook = try myBook() else { return [] }
        return try Set(fetchVocabs(inBookId: myBook.id).compactMap(\.sourceWordId))
    }
}
