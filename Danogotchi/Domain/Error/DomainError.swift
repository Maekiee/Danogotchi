import Foundation

/// 네트워크·저장 기술 실패, 담긴 원래 에러는 오류 보고에만 사용
public enum DomainError: Error {
    case network(underlying: any Error)
    case storage(underlying: any Error)

    public var underlying: any Error {
        switch self {
        case let .network(error), let .storage(error): error
        }
    }
}

// MARK: - 로그에 원래 에러를 남기기 위한 정보 — code는 case 순서와 무관한 고정 값

extension DomainError: CustomNSError {
    public static var errorDomain: String { "danogotchi.domain" }

    public var errorCode: Int {
        switch self {
        case .network: 1
        case .storage: 2
        }
    }

    public var errorUserInfo: [String: Any] { [NSUnderlyingErrorKey: underlying] }
}
