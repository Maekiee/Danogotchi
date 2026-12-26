import Foundation

public enum LocationError: Error {
    case permissionDenied
    case requestInProgress
}

// MARK: - Crashlytics 이슈 묶음 — code는 case 순서와 무관한 고정 값

extension LocationError: CustomNSError {
    public static var errorDomain: String { "danogotchi.location" }

    public var errorCode: Int {
        switch self {
        case .permissionDenied: 1
        case .requestInProgress: 2
        }
    }
}
