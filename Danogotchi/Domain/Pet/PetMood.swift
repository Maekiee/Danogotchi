import Foundation

/// 돌봄 수치로 매번 계산하는 펫 기분
enum PetMood: String, CaseIterable {
    case happy
    case satisfied
    case hungry
    case thirsty
    case bored
    case unpleasant
    case refreshed
    case sad
    case depressed
}
