import Foundation

struct PetActionResult {
    let info: PetStatus
    let rejection: PetActionRejection?
}

enum PetActionRejection {
    case alreadyFull
    case dead
    case notEnoughExperience
    case alive
}
