import Foundation

@MainActor
public protocol ObserveSpeakingTextUseCase: Sendable {
    /// 재생 중인 글자 방출, 재생이 끝나면 nil
    func execute() -> AsyncStream<String?>
}

public struct DefaultObserveSpeakingTextUseCase: ObserveSpeakingTextUseCase {
    let speechSynthesizer: SpeechSynthesizing

    public init(speechSynthesizer: SpeechSynthesizing) {
        self.speechSynthesizer = speechSynthesizer
    }

    public func execute() -> AsyncStream<String?> {
        speechSynthesizer.speakingText
    }
}
