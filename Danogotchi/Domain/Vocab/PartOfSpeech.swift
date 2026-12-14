import Foundation

enum PartOfSpeech: String, CaseIterable {
    case verb
    case noun
    case adj
    case adv

    var title: String {
        switch self {
        case .verb:
            "Verb"
        case .noun:
            "Noun"
        case .adj:
            "Adj."
        case .adv:
            "Adv."
        }
    }
}
