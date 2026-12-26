import Foundation

public enum PhotoThemeError: Error {
    case transferFailed
    case unsupportedFormat
    case encodingFailed
    case invalidCrop
}

// MARK: - Crashlytics 이슈 묶음 — code는 case 순서와 무관한 고정 값

extension PhotoThemeError: CustomNSError {
    public static var errorDomain: String { "danogotchi.photo_theme" }

    public var errorCode: Int {
        switch self {
        case .transferFailed: 1
        case .unsupportedFormat: 2
        case .encodingFailed: 3
        case .invalidCrop: 4
        }
    }
}
