import Foundation
import Util

public enum NetworkError: Error {
    case invalidURL
    case transport(URLError)
    case unauthorized
    case badRequest(message: [String])
    case forbidden(message: [String])
    case notFound(message: [String])
    case serviceUnavailable(statusCode: Int)
    case decoding(DecodingError)
    case unknown(Error)
}

extension NetworkError {
    var errorMessage: [String] {
        switch self {
        case let .badRequest(messages), let .forbidden(messages), let .notFound(messages):
            messages
        default:
            []
        }
    }
    
    var isCancelled: Bool {
        if case let .transport(error) = self { return error.code == .cancelled }
        return false
    }
}

// MARK: - Crashlytics 이슈 묶음 — code는 case 순서와 무관한 고정 값

extension NetworkError: CustomNSError {
    public static var errorDomain: String { "danogotchi.network" }

    public var errorCode: Int {
        switch self {
        case .invalidURL: 1
        case .transport: 2
        case .unauthorized: 3
        case .badRequest: 4
        case .forbidden: 5
        case .notFound: 6
        case .serviceUnavailable: 7
        case .decoding: 8
        case .unknown: 9
        }
    }

    public var errorUserInfo: [String: Any] {
        switch self {
        case let .transport(error):
            return [CrashReporter.InfoKey.urlErrorCode: error.code.rawValue, NSUnderlyingErrorKey: error]

        case let .serviceUnavailable(statusCode):
            return [CrashReporter.InfoKey.httpStatus: statusCode]

        case let .decoding(error):
            let (kind, path) = Self.describe(error)
            return [
                CrashReporter.InfoKey.decodingKind: kind,
                CrashReporter.InfoKey.codingPath: path.map(\.stringValue).joined(separator: ".")
            ]

        case let .unknown(error):
            return [NSUnderlyingErrorKey: error]

        case .invalidURL, .unauthorized, .badRequest, .forbidden, .notFound:
            return [:]
        }
    }

    private static func describe(_ error: DecodingError) -> (kind: String, path: [CodingKey]) {
        switch error {
        case let .typeMismatch(_, context): ("typeMismatch", context.codingPath)
        case let .valueNotFound(_, context): ("valueNotFound", context.codingPath)
        case let .keyNotFound(key, context): ("keyNotFound", context.codingPath + [key])
        case let .dataCorrupted(context): ("dataCorrupted", context.codingPath)
        @unknown default: ("unknown", [])
        }
    }
}
