import Foundation

enum PetLevelUpResult {
    case success(Pet)
    case notEnoughExperience(Pet)
}
