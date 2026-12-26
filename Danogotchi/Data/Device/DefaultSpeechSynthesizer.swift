import AVFoundation
import Domain
import Util

/// 앱에 하나만 두는 발음 재생기
public final class DefaultSpeechSynthesizer: NSObject, SpeechSynthesizing {
    private let synthesizer = AVSpeechSynthesizer()
    private let broadcaster = AsyncBroadcaster<String?>()
    private let playsAudio: Bool
    private(set) var currentUtterance: AVSpeechUtterance?

    /// playsAudio가 false면 음성 서비스를 부르지 않고 상태만 바꿈, 음성 조회가 멈추는 CI 시뮬레이터 테스트용
    public init(playsAudio: Bool = true) {
        self.playsAudio = playsAudio
        super.init()
        synthesizer.delegate = self
    }

    public var speakingText: AsyncStream<String?> {
        broadcaster.stream(current: { [text = currentUtterance?.speechString] in text })
    }

    public func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        currentUtterance = utterance
        broadcaster.send(text)
        guard playsAudio else { return }
        utterance.pitchMultiplier = 1.0
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.5
        synthesizer.speak(utterance)
    }

    /// 앞 발화의 콜백은 다음 발화를 시작한 뒤에 올 수 있어 무시
    private func finish(_ id: ObjectIdentifier) {
        guard currentUtterance.map(ObjectIdentifier.init) == id else { return }
        currentUtterance = nil
        broadcaster.send(nil)
    }
}

/// 콜백 스레드가 문서에 정해져 있지 않아 메인으로 옮겨 처리
extension DefaultSpeechSynthesizer: AVSpeechSynthesizerDelegate {
    public nonisolated func speechSynthesizer(_: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in finish(id) }
    }

    public nonisolated func speechSynthesizer(_: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in finish(id) }
    }
}
