#if DEBUG
    import ConcurrencyExtras
    import Foundation
    import IssueReporting

    @MainActor
    struct MockSpeechSynthesizing: SpeechSynthesizing {
        var speakingTextHandler: @MainActor @Sendable () -> AsyncStream<String?> = {
            reportIssue("SpeechSynthesizing.speakingText is unimplemented")
            return .finished
        }

        var speakHandler: @MainActor @Sendable (String) -> Void = { _ in
            reportIssue("SpeechSynthesizing.speak is unimplemented")
        }

        var speakingText: AsyncStream<String?> { speakingTextHandler() }

        func speak(_ text: String) {
            speakHandler(text)
        }
    }
#endif
