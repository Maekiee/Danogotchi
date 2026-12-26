import Foundation

public enum StudyStatsCategoryKind: Sendable {
    case topic, partOfSpeech

    var identifiers: [String] {
        switch self {
        case .topic: [BookTopic.travel, .business, .emotion, .life].map(\.rawValue) + ["unknown"]
        case .partOfSpeech: [PartOfSpeech.noun, .verb, .adj, .adv].map(\.rawValue) + ["unknown"]
        }
    }

    func identifier(_ rawValue: String?) -> String {
        guard let rawValue, identifiers.contains(rawValue) else { return "unknown" }
        return rawValue
    }
}
