import Foundation

@MainActor
protocol SpeakTextUseCase: Sendable {
    /// 영어 발음 재생
    func execute(text: String)
}

struct DefaultSpeakTextUseCase: SpeakTextUseCase {
    let speechSynthesizer: SpeechSynthesizing

    func execute(text: String) {
        speechSynthesizer.speak(text)
    }
}
