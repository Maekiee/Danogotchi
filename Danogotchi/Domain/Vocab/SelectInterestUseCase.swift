import Foundation

protocol SelectInterestUseCase {
    /// 선택한 주제의 A1만 학습중으로 설정
    @MainActor func execute(topic: BookTopic) async throws
}

final class DefaultSelectInterestUseCase: SelectInterestUseCase {
    private let setActiveBookUseCase: SetActiveBookUseCase
    private let vocabBookRepository: VocabBookRepository
    private let analytics: AnalyticsTracking

    init(
        setActiveBookUseCase: SetActiveBookUseCase,
        vocabBookRepository: VocabBookRepository,
        analytics: AnalyticsTracking
    ) {
        self.setActiveBookUseCase = setActiveBookUseCase
        self.vocabBookRepository = vocabBookRepository
        self.analytics = analytics
    }

    @MainActor
    func execute(topic: BookTopic) async throws {
        let key = VocabBookKey(topic: topic, level: .a1)
        try await setActiveBookUseCase.execute(key: key, isActive: true, loaded: [])
        for book in try vocabBookRepository.readBookSummaries() where book.isActive && book.key != key {
            try vocabBookRepository.setActive(id: book.id, isActive: false)
        }
        analytics.track(.interestSelected(topic: topic))
    }
}
