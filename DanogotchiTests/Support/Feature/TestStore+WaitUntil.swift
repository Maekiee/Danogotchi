import ComposableArchitecture
import Foundation
import Testing

extension TestStore {
    /// 받은 액션을 상태에 반영해 가며 조건을 기다린다 — exhaustivity가 .off인 Store에서 쓴다
    func waitUntil(timeout: TimeInterval = 2, sourceLocation: SourceLocation = #_sourceLocation,
                   _ condition: (State) -> Bool) async {
        let deadline = Date().addingTimeInterval(timeout)
        while true {
            await skipReceivedActions(strict: false)
            if condition(state) { return }
            guard Date() < deadline else {
                Issue.record("조건을 기다리다 시간 초과", sourceLocation: sourceLocation)
                return
            }
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
    }
}
