import AVFoundation
@testable import Data
import Foundation
import Testing

/// 음성 서비스는 CI 시뮬레이터에서 응답하지 않을 수 있으므로 소리 없이 상태만 확인하고 종료 전이는 delegate를 직접 호출한다. 합성기를 여러 개 만들면 음성 서비스가 죽을 수 있어 하나를 함께 쓴다
@MainActor
final class DefaultSpeechSynthesizerTests {
    private static let callbackSource = AVSpeechSynthesizer()

    @Test func speakingTextStartsNilThenFollowsSpeakAndFinish() async throws {
        let synthesizer = DefaultSpeechSynthesizer(playsAudio: false)
        var iterator = synthesizer.speakingText.makeAsyncIterator()

        let initial = await iterator.next()
        #expect(initial == .some(nil), "구독 즉시 현재 값(발음 없음)을 보낸다")

        synthesizer.speak("apple")
        let speaking = await iterator.next()
        #expect(speaking == .some("apple"), "speak는 음성 출력 전에 상태를 먼저 바꾼다")

        try synthesizer.speechSynthesizer(Self.callbackSource, didFinish: #require(synthesizer.currentUtterance))
        let finished = await iterator.next()
        #expect(finished == .some(nil))
    }

    @Test func cancelClearsSpeakingText() async throws {
        let synthesizer = DefaultSpeechSynthesizer(playsAudio: false)
        var iterator = synthesizer.speakingText.makeAsyncIterator()
        _ = await iterator.next()

        synthesizer.speak("banana")
        _ = await iterator.next()

        try synthesizer.speechSynthesizer(Self.callbackSource, didCancel: #require(synthesizer.currentUtterance))
        let cancelled = await iterator.next()
        #expect(cancelled == .some(nil))
    }

    /// 같은 단어를 연달아 재생해도 글자가 아니라 발화로 구분한다
    @Test(arguments: ["banana", "apple"])
    func lateCallbacksOfPreviousUtteranceKeepNextSpeakingText(next: String) async throws {
        let synthesizer = DefaultSpeechSynthesizer(playsAudio: false)
        synthesizer.speak("apple")
        let previous = try #require(synthesizer.currentUtterance)
        synthesizer.speak(next)
        let current = try #require(synthesizer.currentUtterance)

        synthesizer.speechSynthesizer(Self.callbackSource, didCancel: previous)
        synthesizer.speechSynthesizer(Self.callbackSource, didFinish: previous)
        await Task {}.value // 콜백이 메인으로 옮긴 작업이 먼저 끝난다
        var iterator = synthesizer.speakingText.makeAsyncIterator()
        let speaking = await iterator.next()
        #expect(speaking == .some(next))

        synthesizer.speechSynthesizer(Self.callbackSource, didFinish: current)
        let finished = await iterator.next()
        #expect(finished == .some(nil))
    }

    @Test func lateSubscriberReceivesCurrentlySpeakingText() async {
        let synthesizer = DefaultSpeechSynthesizer(playsAudio: false)
        synthesizer.speak("cherry")

        var iterator = synthesizer.speakingText.makeAsyncIterator()
        let current = await iterator.next()
        #expect(current == .some("cherry"))
    }
}
