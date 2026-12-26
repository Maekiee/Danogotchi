import Foundation
import os

/// 같은 값을 모든 구독자에게 전달
public final class AsyncBroadcaster<Element: Sendable>: Sendable {
    private let continuations = OSAllocatedUnfairLock<[UUID: AsyncStream<Element>.Continuation]>(initialState: [:])

    public init() {}

    /// 새 구독 스트림 생성, current가 있으면 즉시 전달
    public func stream(current: (@Sendable () -> Element)? = nil) -> AsyncStream<Element> {
        let (stream, continuation) = AsyncStream.makeStream(of: Element.self, bufferingPolicy: .bufferingNewest(1))
        let id = UUID()
        continuation.onTermination = { [weak self] _ in
            self?.continuations.withLock { _ = $0.removeValue(forKey: id) }
        }
        continuations.withLock {
            if let current { continuation.yield(current()) }
            $0[id] = continuation
        }
        return stream
    }

    public func send(_ value: Element) {
        continuations.withLock { $0.values.forEach { $0.yield(value) } }
    }
}
