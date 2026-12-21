import Foundation

@MainActor
protocol SpeechSynthesizing: AnyObject, Sendable {
    var speakingText: AsyncStream<String?> { get }
    func speak(_ text: String)
    func stop()
}
