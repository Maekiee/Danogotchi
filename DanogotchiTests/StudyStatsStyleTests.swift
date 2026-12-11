@testable import Danogotchi
import Foundation
import Testing

final class StudyStatsStyleTests {
    private let unknown = String(localized: "미분류")

    @Test func topicTitleNamesEachRecommendedBook() {
        let expected = ["travel": "여행", "business": "비즈니스", "emotion": "감정", "life": "일상"]
        for (id, title) in expected {
            #expect(StudyStatsStyle.topicTitle(id) == String(localized: String.LocalizationValue(title)), Comment(rawValue: id))
        }
    }

    /// 나의 단어장은 주제 통계에서 미분류로 묶인다
    @Test func topicTitleFallsBackToUnknownForMyBookAndUnknownValues() {
        for id in ["myBook", "unknown", "new-topic", "", nil] {
            #expect(StudyStatsStyle.topicTitle(id) == unknown, Comment(rawValue: String(describing: id)))
        }
    }

    @Test func partTitleNamesEachPartOfSpeech() {
        let expected = ["noun": "명사", "verb": "동사", "adj": "형용사", "adv": "부사"]
        for (id, title) in expected {
            #expect(StudyStatsStyle.partTitle(id) == String(localized: String.LocalizationValue(title)), Comment(rawValue: id))
        }
    }

    @Test func partTitleFallsBackToUnknown() {
        for id in ["unknown", "new-part", "", nil] {
            #expect(StudyStatsStyle.partTitle(id) == unknown, Comment(rawValue: String(describing: id)))
        }
    }

    @Test func percentRoundsAndShowsDashWithoutAnswers() {
        #expect(StudyStatsStyle.percent(0, 0) == "—")
        #expect(StudyStatsStyle.percent(0, 3) == "0%")
        #expect(StudyStatsStyle.percent(1, 3) == "33%")
        #expect(StudyStatsStyle.percent(2, 3) == "67%")
        #expect(StudyStatsStyle.percent(3, 3) == "100%")
    }
}
