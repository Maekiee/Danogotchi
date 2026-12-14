import ComposableArchitecture

extension Reducer where Action: CasePathable {
    /// delegate 액션을 Coordinator로 넘긴다. Coordinator가 사라지는 3단계에서 함께 삭제
    func forwarding<Delegate>(
        _ toDelegate: CaseKeyPath<Action, Delegate>,
        to handler: @escaping @MainActor @Sendable (Delegate) -> Void
    ) -> some ReducerOf<Self> {
        CombineReducers {
            self
            Reduce { _, action in
                guard let event = action[case: toDelegate] else { return .none }
                return .run { _ in await handler(event) }
            }
        }
    }
}
