import Foundation

enum PhotoThemeError: Error {
    case transferFailed
    case unsupportedFormat
    case encodingFailed
    case invalidCrop
}

// MARK: - Crashlytics 이슈 묶음 — code는 case 순서와 무관한 고정 값
extension PhotoThemeError: CustomNSError {
    static var errorDomain: String { "danogotchi.photo_theme" }

    var errorCode: Int {
        switch self {
        case .transferFailed: return 1
        case .unsupportedFormat: return 2
        case .encodingFailed: return 3
        case .invalidCrop: return 4
        }
    }
}
