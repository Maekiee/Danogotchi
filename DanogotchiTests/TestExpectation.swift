import ComposableArchitecture
import Foundation
import Testing

/// XCTestExpectation 대신 쓰는 기다림 — 테스트 본문 밖에서 오는 콜백을 시간 제한 안에서 기다린다
final class TestExpectation: Sendable {
    private struct State {
        var count = 0
        var expectedFulfillmentCount = 1
        var isInverted = false
        var assertForOverFulfill = true
    }

    let description: String
    private let state = LockIsolated(State())

    init(description: String) {
        self.description = description
    }

    /// 아래 세 값은 기다리기 전에만 바꾼다
    var expectedFulfillmentCount: Int {
        get { state.expectedFulfillmentCount }
        set { state.withValue { $0.expectedFulfillmentCount = newValue } }
    }

    var isInverted: Bool {
        get { state.isInverted }
        set { state.withValue { $0.isInverted = newValue } }
    }

    var assertForOverFulfill: Bool {
        get { state.assertForOverFulfill }
        set { state.withValue { $0.assertForOverFulfill = newValue } }
    }

    func fulfill() {
        state.withValue { $0.count += 1 }
    }

    var fulfillmentCount: Int { state.count }

    var isMet: Bool {
        fulfillmentCount >= expectedFulfillmentCount
    }
}

/// XCTest fulfillment(of:timeout:)와 같은 조건으로 기다리고 실패를 남긴다
/// - inverted가 있으면 시간 제한까지 기다리고, 없으면 모두 채워지는 즉시 끝난다
/// shortcut: 초과 호출은 기다림이 끝날 때만 검사한다, 기다림 뒤 초과 호출까지 잡아야 하면 fulfill()에서 기록한다
func fulfillment(of expectations: [TestExpectation], timeout: TimeInterval,
                 sourceLocation: SourceLocation = #_sourceLocation) async {
    let waitsFullTimeout = expectations.contains { $0.isInverted }
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline {
        if expectations.contains(where: { $0.isInverted && $0.isMet }) { break }
        if !waitsFullTimeout, expectations.allSatisfy(\.isMet) { break }
        try? await Task.sleep(nanoseconds: 1_000_000)
    }
    for expectation in expectations {
        if expectation.isInverted {
            if expectation.isMet {
                Issue.record("일어나면 안 되는 일이 일어났다: \(expectation.description)", sourceLocation: sourceLocation)
            }
        } else if !expectation.isMet {
            Issue.record("기다리다 시간 초과: \(expectation.description)", sourceLocation: sourceLocation)
        } else if expectation.assertForOverFulfill, expectation.fulfillmentCount > expectation.expectedFulfillmentCount {
            Issue.record("기대보다 많이 일어났다: \(expectation.description)", sourceLocation: sourceLocation)
        }
    }
}
