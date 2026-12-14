import Foundation

protocol SpeechSynthesizing: AnyObject {
    var speakingText: AsyncStream<String?> { get }
    func speak(_ text: String)
    func stop()
}
