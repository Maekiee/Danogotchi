import Foundation

@MainActor
public protocol SelectInterestUseCase: Sendable {
    /// 선택한 주제의 A1만 학습중으로 설정
    func execute(topic: BookTopic) async throws
}

public struct DefaultSelectInterestUseCase: SelectInterestUseCase {
    let setActiveBookUseCase: SetActiveBookUseCase
    let vocabBookRepository: VocabBookRepository
    let analytics: AnalyticsTracking

    public init(setActiveBookUseCase: SetActiveBookUseCase, vocabBookRepository: VocabBookRepository, analytics: AnalyticsTracking) {
        self.setActiveBookUseCase = setActiveBookUseCase
        self.vocabBookRepository = vocabBookRepository
        self.analytics = analytics
    }

    public func execute(topic: BookTopic) async throws {
        let key = VocabBookKey(topic: topic, level: .a1)
        try await setActiveBookUseCase.execute(key: key, isActive: true, loaded: [])
        for book in try vocabBookRepository.readBookSummaries() where book.isActive && book.key != key {
            try vocabBookRepository.setActive(id: book.id, isActive: false)
        }
        analytics.track(.interestSelected(topic: topic))
    }
}
