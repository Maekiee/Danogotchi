import Foundation

@MainActor
protocol SpeechSynthesizing: Sendable {
    var speakingText: AsyncStream<String?> { get }
    func speak(_ text: String)
}
