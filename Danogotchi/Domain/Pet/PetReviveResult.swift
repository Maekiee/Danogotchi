import Foundation

enum PetReviveResult {
    case success(Pet)
    /// 살아 있어 부활할 수 없다 — 정산 결과만 저장한다
    case alive(Pet)
}
