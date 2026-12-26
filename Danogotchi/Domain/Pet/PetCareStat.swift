import Foundation

/// 돌보기 대상 수치
public enum PetCareStat: String, CaseIterable, Sendable {
    case satiety
    case hydration
    case fun
    case cleanliness

    public var keyPath: WritableKeyPath<PetState, Double> {
        switch self {
        case .satiety:
            \.satiety
        case .hydration:
            \.hydration
        case .fun:
            \.fun
        case .cleanliness:
            \.cleanliness
        }
    }
}
