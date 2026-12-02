import Foundation

/// 하트 한 칸의 채움 정도. HP 1 = 1칸이고 하트 하나가 4칸이다.
enum PetHeartFill {
    case empty
    case oneThird
    case half
    case twoThirds
    case full
}
