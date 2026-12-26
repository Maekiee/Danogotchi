import Domain
import Foundation

/// Firestore `topicVocabs/{topic}_{level}` 문서
struct TopicVocabsDTO: Decodable {
    struct Word: Decodable {
        let id: String
        let word: String
        let pos: String?
        let meaning: [String: String]
    }

    let words: [Word]

    /// 도메인 변환, 앱 언어에 맞는 뜻 선택·잘못된 단어 제외
    func toDomain(key: VocabBookKey, language: String?, base: Date) -> [Vocab] {
        let meaningKey = language == "ja" ? "ja" : "ko"
        return words.enumerated().compactMap { index, word in
            guard let id = UUID(uuidString: word.id), let meaning = word.meaning[meaningKey] else { return nil }
            return Vocab(
                id: id,
                word: word.word,
                meaning: meaning,
                bookType: key.topic,
                level: key.level,
                partOfSpeech: word.pos.flatMap(PartOfSpeech.init(rawValue:)),
                sourceWordId: nil,
                createAt: base.addingTimeInterval(Double(index) / 1000)
            )
        }
    }
}
