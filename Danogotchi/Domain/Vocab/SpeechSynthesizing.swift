import Foundation

@MainActor
public protocol SpeechSynthesizing: Sendable {
    var speakingText: AsyncStream<String?> { get }
    func speak(_ text: String)
}
