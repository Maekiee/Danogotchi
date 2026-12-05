import Foundation

/// Crashlytics custom key 값, 구간·단계로 묶어 종류 최소화
enum CrashContext {
    static func vocabCountBucket(_ count: Int) -> String {
        switch count {
        case ..<1: return "0"
        case 1...50: return "1-50"
        case 51...200: return "51-200"
        default: return "201+"
        }
    }

    /// 펫 단계 값, 현재 시각 기준 정산(저장 없음)
    static func petStage(_ pet: Pet?, now: Date) -> String {
        guard let pet else { return "none" }
        return pet.state.settled(now: now).isDead ? "dead" : String(pet.level)
    }
}
