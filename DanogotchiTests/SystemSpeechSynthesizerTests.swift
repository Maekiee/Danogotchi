import AVFoundation
@testable import Danogotchi
import Foundation
import Testing

/// 음성 서비스는 CI 시뮬레이터에서 응답하지 않을 수 있으므로 소리 없이 상태만 확인하고 종료 전이는 delegate를 직접 호출한다
@MainActor
final class SystemSpeechSynthesizerTests {
    @Test func speakingTextStartsNilThenFollowsSpeakAndFinish() async {
        let synthesizer = SystemSpeechSynthesizer(playsAudio: false)
        var iterator = synthesizer.speakingText.makeAsyncIterator()

        let initial = await iterator.next()
        #expect(initial == .some(nil), "구독 즉시 현재 값(발음 없음)을 보낸다")

        synthesizer.speak("apple")
        let speaking = await iterator.next()
        #expect(speaking == .some("apple"), "speak는 음성 출력 전에 상태를 먼저 바꾼다")

        synthesizer.speechSynthesizer(AVSpeechSynthesizer(), didFinish: AVSpeechUtterance(string: "apple"))
        let finished = await iterator.next()
        #expect(finished == .some(nil))
    }

    @Test func cancelClearsSpeakingText() async {
        let synthesizer = SystemSpeechSynthesizer(playsAudio: false)
        var iterator = synthesizer.speakingText.makeAsyncIterator()
        _ = await iterator.next()

        synthesizer.speak("banana")
        _ = await iterator.next()

        synthesizer.speechSynthesizer(AVSpeechSynthesizer(), didCancel: AVSpeechUtterance(string: "banana"))
        let cancelled = await iterator.next()
        #expect(cancelled == .some(nil))
    }

    @Test func lateSubscriberReceivesCurrentlySpeakingText() async {
        let synthesizer = SystemSpeechSynthesizer(playsAudio: false)
        synthesizer.speak("cherry")

        // 셀이 재사용되어 늦게 구독해도 현재 발음 중인 단어를 바로 안다
        var iterator = synthesizer.speakingText.makeAsyncIterator()
        let current = await iterator.next()
        #expect(current == .some("cherry"))
    }
}
