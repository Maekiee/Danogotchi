import Foundation

@MainActor
protocol SelectInterestUseCase: Sendable {
    /// 선택한 주제의 A1만 학습중으로 설정
    func execute(topic: BookTopic) async throws
}

struct DefaultSelectInterestUseCase: SelectInterestUseCase {
    let setActiveBookUseCase: SetActiveBookUseCase
    let vocabBookRepository: VocabBookRepository
    let analytics: AnalyticsTracking

    func execute(topic: BookTopic) async throws {
        let key = VocabBookKey(topic: topic, level: .a1)
        try await setActiveBookUseCase.execute(key: key, isActive: true, loaded: [])
        for book in try vocabBookRepository.readBookSummaries() where book.isActive && book.key != key {
            try vocabBookRepository.setActive(id: book.id, isActive: false)
        }
        analytics.track(.interestSelected(topic: topic))
    }
}
