import Foundation

@MainActor
protocol ObserveSpeakingTextUseCase: Sendable {
    /// 재생 중인 글자 방출, 재생이 끝나면 nil
    func execute() -> AsyncStream<String?>
}

struct DefaultObserveSpeakingTextUseCase: ObserveSpeakingTextUseCase {
    let speechSynthesizer: SpeechSynthesizing

    func execute() -> AsyncStream<String?> {
        speechSynthesizer.speakingText
    }
}
