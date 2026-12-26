#if DEBUG
    import Domain
    import Foundation

    extension Vocab {
        /// 나의 단어장에 있는 예시 단어
        public static func mock(word: String = "apple", meaning: String = "사과", bookType: BookTopic = .myBook) -> Vocab {
            Vocab(
                id: UUID(), word: word, meaning: meaning, bookType: bookType, level: nil,
                partOfSpeech: .noun, sourceWordId: nil, createAt: Date(timeIntervalSince1970: 1_700_000_000)
            )
        }
    }
#endif
