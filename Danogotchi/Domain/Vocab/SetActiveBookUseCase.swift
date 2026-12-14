import Foundation

protocol SetActiveBookUseCase {
    /// 단어장 학습중 여부 변경, 받지 않은 단어장을 켜면 단어 저장
    @MainActor func execute(key: VocabBookKey, isActive: Bool, loaded: [Vocab]) async throws
}

final class DefaultSetActiveBookUseCase: SetActiveBookUseCase {
    private let vocabBookRepository: VocabBookRepository
    private let remoteVocabBookRepository: RemoteVocabBookRepository
    private let analytics: AnalyticsTracking

    init(
        vocabBookRepository: VocabBookRepository,
        remoteVocabBookRepository: RemoteVocabBookRepository,
        analytics: AnalyticsTracking
    ) {
        self.vocabBookRepository = vocabBookRepository
        self.remoteVocabBookRepository = remoteVocabBookRepository
        self.analytics = analytics
    }

    @MainActor
    func execute(key: VocabBookKey, isActive: Bool, loaded: [Vocab]) async throws {
        if let book = try vocabBookRepository.readBookSummary(key: key) {
            try vocabBookRepository.setActive(id: book.id, isActive: isActive)
            analytics.track(.vocabBookToggled(key: key, isActive: isActive))
            return
        }
        guard isActive else { return }

        var vocabs = loaded
        if vocabs.isEmpty {
            vocabs = try await remoteVocabBookRepository.fetchVocabs(key: key)
            if let book = try vocabBookRepository.readBookSummary(key: key) {
                try vocabBookRepository.setActive(id: book.id, isActive: true)
                analytics.track(.vocabBookToggled(key: key, isActive: true))
                return
            }
        }
        guard !vocabs.isEmpty else { throw VocabBookDownloadError.emptyBook }
        _ = try vocabBookRepository.importBook(key: key, vocabs: vocabs, isActive: true)
        analytics.track(.vocabBookToggled(key: key, isActive: true))
    }
}
