import Foundation

/// 돌보기 대상 수치
enum PetCareStat: String, CaseIterable {
    case satiety
    case hydration
    case fun
    case cleanliness

    var keyPath: WritableKeyPath<PetState, Double> {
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
