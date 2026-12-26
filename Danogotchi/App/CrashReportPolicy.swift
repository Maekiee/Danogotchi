import Core
import CoreLocation
import Domain
import FirebaseFirestore
import Foundation
import UserNotifications

/// non-fatal 기록 여부 판단, 오프라인·취소·권한 거부 제외
enum CrashReportPolicy {
    private static let expectedURLErrorCodes: Set<URLError.Code> = [
        .cancelled, .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff
    ]

    /// 기술 실패는 담긴 원래 에러로 보고, 이슈 묶음과 기록 여부 판단을 유지
    static func unwrapped(_ error: Error) -> Error {
        (error as? DomainError)?.underlying ?? error
    }

    static func shouldRecord(_ error: Error) -> Bool {
        switch error {
        case is CancellationError, LocationError.permissionDenied:
            false
        case let NetworkError.transport(urlError):
            shouldRecord(urlError)
        case let urlError as URLError:
            !expectedURLErrorCodes.contains(urlError.code)
        case let locationError as CLError:
            locationError.code != .denied && locationError.code != .locationUnknown
        case let notificationError as UNError:
            notificationError.code != .notificationsNotAllowed
        case let firestoreError as FirestoreErrorCode:
            firestoreError.code != .unavailable
        default:
            true
        }
    }
}
