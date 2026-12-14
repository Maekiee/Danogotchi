import Foundation

protocol CardDisplayable {
    var cardTitle: String { get }
    var cardSubtitle: String { get }
    var cardChipText: Int? { get }
    var cardAccuracy: Double? { get }
    var cardPartOfSpeech: String? { get }
}

/// Domain이 DesignSystem을 모르도록 표현 계층에서 채택
extension VocabDisplayInfo: CardDisplayable {
    var cardTitle: String { word.word }
    var cardSubtitle: String { word.meaning }
    var cardChipText: Int? { learningCount }
    var cardAccuracy: Double? { accuracy }
    var cardPartOfSpeech: String? { word.partOfSpeech?.title }
}
