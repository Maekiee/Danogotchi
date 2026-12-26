import Domain
import Foundation

/// Domain이 화면 표현을 모르도록 표현 계층에 둔 카드용 값
extension LearningVocab {
    var cardTitle: String { word.word }
    var cardSubtitle: String { word.meaning }
    var cardPartOfSpeech: String? { word.partOfSpeech?.title }
}
