import Foundation

enum PetCareResult {
    case success(PetState)
    case alreadyFull(PetState)
    case dead(PetState)
}
