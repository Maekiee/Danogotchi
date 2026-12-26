import Domain
import Foundation

extension PartOfSpeech {
    public var title: String {
        switch self {
        case .verb: "Verb"
        case .noun: "Noun"
        case .adj: "Adj."
        case .adv: "Adv."
        }
    }

    /// 품사 이름, 모르는 값은 미분류
    public static func title(_ rawValue: String?) -> String {
        switch PartOfSpeech(rawValue: rawValue ?? "") {
        case .noun: String(localized: "명사")
        case .verb: String(localized: "동사")
        case .adj: String(localized: "형용사")
        case .adv: String(localized: "부사")
        case nil: String(localized: "미분류")
        }
    }
}
