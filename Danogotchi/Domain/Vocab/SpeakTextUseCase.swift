import Foundation

@MainActor
public protocol SpeakTextUseCase: Sendable {
    /// 영어 발음 재생
    func execute(text: String)
}

public struct DefaultSpeakTextUseCase: SpeakTextUseCase {
    let speechSynthesizer: SpeechSynthesizing

    public init(speechSynthesizer: SpeechSynthesizing) {
        self.speechSynthesizer = speechSynthesizer
    }

    public func execute(text: String) {
        speechSynthesizer.speak(text)
    }
}
