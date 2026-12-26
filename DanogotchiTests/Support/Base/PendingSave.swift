import Testing

/// 저장 완료 시점을 테스트가 직접 정하도록 continuation을 붙잡아 둔다
@MainActor
final class PendingSave {
    private(set) var rawURLs: [String] = []
    private var pending: CheckedContinuation<Void, Error>?
    var onStart: (@Sendable () -> Void)?

    func start(rawURL: String) async throws {
        rawURLs.append(rawURL)
        #expect(pending == nil, "A pending save must not be replaced by another submit")
        try await withCheckedThrowingContinuation { continuation in
            pending = continuation
            onStart?()
            onStart = nil
        }
    }

    func complete(_ result: Result<Void, Error>) {
        guard let pending else {
            Issue.record("No pending save")
            return
        }
        self.pending = nil
        pending.resume(with: result)
    }
}
