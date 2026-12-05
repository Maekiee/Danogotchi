import AVFoundation

/// 앱에 하나만 두는 발음 재생기, 메인 스레드 전용이라 unchecked Sendable
final class SystemSpeechSynthesizer: NSObject, SpeechSynthesizing, @unchecked Sendable {
    private let synthesizer = AVSpeechSynthesizer()
    private let broadcaster = AsyncBroadcaster<String?>()
    private var currentText: String?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    var speakingText: AsyncStream<String?> {
        return broadcaster.stream(current: { self.currentText })
    }

    func speak(_ text: String) {
        update(text)
        let utterance = AVSpeechUtterance(string: text)
        utterance.pitchMultiplier = 1.0
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.5
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    private func update(_ text: String?) {
        currentText = text
        broadcaster.send(text)
    }
}

extension SystemSpeechSynthesizer: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        update(nil)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        update(nil)
    }
}
