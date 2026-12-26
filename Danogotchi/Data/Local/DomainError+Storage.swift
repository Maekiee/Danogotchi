import Domain
import Foundation

extension DomainError {
    /// 저장 기술 실패만 storage로 감쌈, 업무 에러와 취소는 그대로 전달
    @discardableResult
    static func wrappingStorage<Value>(_ body: () throws -> Value) throws -> Value {
        do {
            return try body()
        } catch {
            switch error {
            case is PersistenceError, is StudyStatsDataError, is CancellationError, is Self: throw error
            default: throw storage(underlying: error)
            }
        }
    }
}
