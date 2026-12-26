import Foundation

public protocol ObserveActiveBookUseCase: Sendable {
    /// 학습중 단어장이 바뀔 때마다 방출
    func execute() -> AsyncStream<Void>
}

public struct DefaultObserveActiveBookUseCase: ObserveActiveBookUseCase {
    let vocabBookRepository: VocabBookRepository

    public init(vocabBookRepository: VocabBookRepository) {
        self.vocabBookRepository = vocabBookRepository
    }

    public func execute() -> AsyncStream<Void> {
        vocabBookRepository.activeBookChanged
    }
}
