import Foundation

// 같은 값을 모든 구독자에게 전달
// swiftlint:disable:next concurrency_escape_hatch - NSLock으로 보호, 잠금 안에서 현재 값을 읽어야 함
final class AsyncBroadcaster<Element: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuations: [UUID: AsyncStream<Element>.Continuation] = [:]

    /// 새 구독 스트림 생성, current가 있으면 즉시 전달
    func stream(current: (() -> Element)? = nil) -> AsyncStream<Element> {
        let (stream, continuation) = AsyncStream.makeStream(of: Element.self, bufferingPolicy: .bufferingNewest(1))
        let id = UUID()
        continuation.onTermination = { [weak self] _ in
            guard let self else { return }
            lock.withLock { _ = self.continuations.removeValue(forKey: id) }
        }
        lock.withLock {
            if let current { continuation.yield(current()) }
            continuations[id] = continuation
        }
        return stream
    }

    func send(_ value: Element) {
        lock.withLock { continuations.values.forEach { $0.yield(value) } }
    }
}
