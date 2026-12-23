import Foundation

protocol ObserveActiveBookUseCase: Sendable {
    /// 학습중 단어장이 바뀔 때마다 방출
    func execute() -> AsyncStream<Void>
}

struct DefaultObserveActiveBookUseCase: ObserveActiveBookUseCase {
    let vocabBookRepository: VocabBookRepository

    func execute() -> AsyncStream<Void> {
        vocabBookRepository.activeBookChanged
    }
}
