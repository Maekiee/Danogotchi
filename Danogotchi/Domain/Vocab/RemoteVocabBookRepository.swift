import Foundation

public protocol RemoteVocabBookRepository: Sendable {
    func fetchBooks() async throws -> [RemoteVocabBook]
    /// 단어 조회, 단어 id는 서버 UUID 유지
    func fetchVocabs(key: VocabBookKey) async throws -> [Vocab]
}
