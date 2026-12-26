import Domain
import Foundation

extension BookTopic {
    /// 주제 이름, 나의 단어장과 모르는 값은 미분류
    public static func title(_ rawValue: String?) -> String {
        switch BookTopic(rawValue: rawValue ?? "") {
        case .travel: String(localized: "여행")
        case .business: String(localized: "비즈니스")
        case .emotion: String(localized: "감정")
        case .life: String(localized: "일상")
        case .myBook, nil: String(localized: "미분류")
        }
    }
}
