@testable import Danogotchi
import Testing

/// 취소를 무시하고 응답하는 서버도 재현할 수 있도록 continuation을 직접 완료한다
actor PendingSearches {
    private let requests: [TestExpectation]
    private var pending: [Int: CheckedContinuation<ThemePhotoPage, Error>] = [:]
    private(set) var calls: [(query: String, page: Int)] = []
    private(set) var cancelledCalls: [Int] = []

    init(requests: [TestExpectation]) {
        self.requests = requests
    }

    func search(query: String, page: Int) async throws -> ThemePhotoPage {
        let index = calls.count
        calls.append((query, page))
        guard index < requests.count else {
            Issue.record("Unexpected request: \(query), page \(page)")
            throw CancellationError()
        }
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                pending[index] = continuation
                requests[index].fulfill()
            }
        } onCancel: {
            Task { await self.markCancelled(index) }
        }
    }

    private func markCancelled(_ index: Int) { cancelledCalls.append(index) }

    func complete(_ index: Int, with result: Result<ThemePhotoPage, Error>) {
        guard let continuation = pending.removeValue(forKey: index) else {
            Issue.record("No pending request at index \(index)")
            return
        }
        continuation.resume(with: result)
    }
}
