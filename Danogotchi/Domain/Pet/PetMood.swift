import Foundation

/// 돌봄 수치로 매번 계산하는 펫 기분
public enum PetMood: String, CaseIterable, Sendable {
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
