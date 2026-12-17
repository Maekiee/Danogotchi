import AVFoundation

/// 앱에 하나만 두는 발음 재생기
final class SystemSpeechSynthesizer: NSObject, SpeechSynthesizing {
    private let synthesizer = AVSpeechSynthesizer()
    private let broadcaster = AsyncBroadcaster<String?>()
    private let playsAudio: Bool
    private var currentText: String?
    /// 마지막으로 재생한 발화, 해제된 객체의 식별자가 다시 쓰이지 않게 끝날 때까지 붙잡음
    private(set) var currentUtterance: AVSpeechUtterance?

    /// playsAudio가 false면 음성 서비스를 부르지 않고 상태만 바꿈, 음성 조회가 멈추는 CI 시뮬레이터 테스트용
    init(playsAudio: Bool = true) {
        self.playsAudio = playsAudio
        super.init()
        synthesizer.delegate = self
    }

    var speakingText: AsyncStream<String?> {
        broadcaster.stream(current: { [currentText] in currentText })
    }

    func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        currentUtterance = utterance
        update(text)
        guard playsAudio else { return }
        utterance.pitchMultiplier = 1.0
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.5
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    /// 앞 발화의 콜백은 다음 발화를 시작한 뒤에 올 수 있어 무시
    private func finish(_ id: ObjectIdentifier) {
        guard currentUtterance.map(ObjectIdentifier.init) == id else { return }
        currentUtterance = nil
        update(nil)
    }

    private func update(_ text: String?) {
        currentText = text
        broadcaster.send(text)
    }
}

/// 콜백 스레드가 문서에 정해져 있지 않아 메인으로 옮겨 처리
extension SystemSpeechSynthesizer: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in finish(id) }
    }

    nonisolated func speechSynthesizer(_: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in finish(id) }
    }
}
