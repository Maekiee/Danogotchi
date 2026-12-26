import Domain
import SwiftUI

extension WordAccuracyCard {
    /// 단어 통계로 카드 만들기, 정답 횟수 문구만 화면마다 다름
    public init(word: VocabStats, countText: String) {
        self.init(
            partTitle: PartOfSpeech.title(word.snapshot.partOfSpeechSnapshot),
            countText: countText,
            word: word.snapshot.wordSnapshot,
            meaning: word.snapshot.meaningSnapshot,
            percent: word.accuracyPercent
        )
    }
}
