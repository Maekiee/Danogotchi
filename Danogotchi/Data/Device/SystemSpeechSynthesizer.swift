import AVFoundation

/// 앱에 하나만 두는 발음 재생기, 메인 스레드 전용이라 unchecked Sendable
final class SystemSpeechSynthesizer: NSObject, SpeechSynthesizing, @unchecked Sendable {
    private let synthesizer = AVSpeechSynthesizer()
    private let broadcaster = AsyncBroadcaster<String?>()
    private let playsAudio: Bool
    private var currentText: String?

    /// playsAudio가 false면 음성 서비스를 부르지 않고 상태만 바꿈, 음성 조회가 멈추는 CI 시뮬레이터 테스트용
    init(playsAudio: Bool = true) {
        self.playsAudio = playsAudio
        super.init()
        synthesizer.delegate = self
    }

    var speakingText: AsyncStream<String?> {
        broadcaster.stream(current: { self.currentText })
    }

    func speak(_ text: String) {
        update(text)
        guard playsAudio else { return }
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
    func speechSynthesizer(_: AVSpeechSynthesizer, didFinish _: AVSpeechUtterance) {
        update(nil)
    }

    func speechSynthesizer(_: AVSpeechSynthesizer, didCancel _: AVSpeechUtterance) {
        update(nil)
    }
}
