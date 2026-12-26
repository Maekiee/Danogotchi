import Foundation

public struct PetActionResult: Sendable {
    public let info: PetStatus
    public let rejection: PetActionRejection?
}

public enum PetActionRejection: Sendable {
    case alreadyFull
    case dead
    case notEnoughExperience
    case alive
}
