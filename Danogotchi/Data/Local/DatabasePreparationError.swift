import Foundation

/// 앱 시작 시 DB 준비 실패 단계와 원인 에러
struct DatabasePreparationError: Error {
    enum Stage: Int {
        case preflight = 1
        case loadStore = 2
        case backfill = 3
        case seed = 4
    }

    let stage: Stage
    let underlying: Error

    /// 에러에 실패 단계 추가, 이미 단계가 있으면 유지
    static func tagging(_ stage: Stage, _ body: () throws -> Void) throws {
        do {
            try body()
        } catch let error as Self {
            throw error
        } catch {
            throw Self(stage: stage, underlying: error)
        }
    }
}

// MARK: - Crashlytics 이슈 묶음 — 단계가 code

extension DatabasePreparationError: CustomNSError {
    static var errorDomain: String { "danogotchi.database_preparation" }
    var errorCode: Int { stage.rawValue }
    var errorUserInfo: [String: Any] { [NSUnderlyingErrorKey: underlying] }
}
