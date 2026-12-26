import Domain
import Foundation

public struct EggItem: Hashable, Sendable {
    let index: Int
    let petType: PetType?
    let isSelected: Bool
    var isComingSoon: Bool { petType == nil }
}
