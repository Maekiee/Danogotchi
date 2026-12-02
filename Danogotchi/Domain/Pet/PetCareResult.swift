import Foundation

enum PetCareResult {
    case success(PetState)
    /// 대상 수치가 이미 `careThreshold` 이상 — 정산 결과는 저장해야 하므로 상태를 함께 돌려준다
    case alreadyFull(PetState)
    /// 정산 결과 사망 — 요청한 돌보기는 적용하지 않지만 정산 결과는 저장한다
    case dead(PetState)
}
