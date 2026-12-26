#if DEBUG
    import Domain
    import Foundation

    extension StudyStatsRecords {
        /// 최근 3주 동안 8일에 걸쳐 단어 5개를 푼 예시 기록
        public static func mock(now: Date) -> StudyStatsRecords {
            func vocab(_ word: String, _ meaning: String, _ topic: BookTopic, _ part: PartOfSpeech) -> Vocab {
                Vocab(
                    id: UUID(), word: word, meaning: meaning, bookType: topic,
                    level: nil, partOfSpeech: part, sourceWordId: nil, createAt: now
                )
            }
            let words = [
                vocab("journey", "여행", .travel, .noun), vocab("prepare", "준비하다", .life, .verb),
                vocab("efficient", "효율적인", .business, .adj), vocab("happily", "행복하게", .emotion, .adv),
                vocab("moment", "순간", .myBook, .noun)
            ]
            let histories = [20, 8, 5, 4, 3, 2, 1, 0].flatMap { offset -> [LearningHistory] in
                guard let day = Calendar.current.date(byAdding: .day, value: -offset, to: now) else { return [] }
                let date = day.addingTimeInterval(-600)
                let session = QuizSession(id: UUID(), startedAt: date, questionCount: words.count)
                return words.enumerated().map { index, word in
                    QuizAnswer(
                        id: UUID(), word: word, isCorrect: (index + offset) % 3 != 0,
                        createAt: date.addingTimeInterval(Double(index * 10)), session: session, questionIndex: index
                    ).history
                }
            }
            return StudyStatsRecords(histories: histories, sessions: [])
        }
    }
#endif
