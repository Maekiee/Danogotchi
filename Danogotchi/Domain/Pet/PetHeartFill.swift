import Foundation

/// 하트 한 칸의 채움 정도, 하트 1개 = HP 4
public enum PetHeartFill: Sendable {
    case empty
    case oneThird
    case half
    case twoThirds
    case full
}
