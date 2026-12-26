import Domain
import FirebaseFirestore
import Foundation

/// Firestore 단어장 저장소, 단어장 1권 = 문서 1개, 문서 변환은 호출한 쪽 actor 밖에서 실행
public final class DefaultRemoteVocabBookRepository {
    public init() {}
}

extension DefaultRemoteVocabBookRepository: RemoteVocabBookRepository {
    @concurrent public func fetchBooks() async throws -> [RemoteVocabBook] {
        do {
            let snapshot = try await Firestore.firestore().collection("topics").getDocuments(source: .server)
            return snapshot.documents.compactMap { try? $0.data(as: TopicDTO.self).toDomain() }
        } catch {
            throw DomainError.network(underlying: error)
        }
    }

    @concurrent public func fetchVocabs(key: VocabBookKey) async throws -> [Vocab] {
        do {
            let dto = try await Firestore.firestore().collection("topicVocabs").document(key.id)
                .getDocument(as: TopicVocabsDTO.self)
            return dto.toDomain(key: key, language: Bundle.main.preferredLocalizations.first, base: Date())
        } catch {
            throw DomainError.network(underlying: error)
        }
    }
}
