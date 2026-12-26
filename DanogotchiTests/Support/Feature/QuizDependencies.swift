import ComposableArchitecture
import Foundation

/// 퀴즈 State와 Reducer가 쓰는 기본 dependency를 고정
func fixQuizDependencies(_ values: inout DependencyValues, uuid: UUIDGenerator = .incrementing) {
    values.uuid = uuid
    values.date = .constant(statsDate())
    values.withRandomNumberGenerator = WithRandomNumberGenerator(SystemRandomNumberGenerator())
}
