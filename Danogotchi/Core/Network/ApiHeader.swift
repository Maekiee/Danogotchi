import Foundation

public enum APIHeader: Sendable {
    case applicationJSON
    
    var field: (name: String, value: String) {
        switch self {
        case .applicationJSON: ("Content-Type", "application/json")
        }
    }

    public static func dict(_ headers: [Self]) -> [String: String] {
        Dictionary(uniqueKeysWithValues: headers.map { ($0.field.name, $0.field.value) })
    }
}
