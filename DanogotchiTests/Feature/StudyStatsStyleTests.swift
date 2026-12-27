@testable import DesignSystem
@testable import Domain
@testable import FeatureStudyStats
import Foundation
import Testing

final class StudyStatsStyleTests {
    private let unknown = String(localized: "미분류")

    @Test func topicTitleNamesEachRecommendedBook() {
        let expected = ["travel": "여행", "business": "비즈니스", "emotion": "감정", "life": "일상"]
        for (id, title) in expected {
            #expect(BookTopic.title(id) == String(localized: String.LocalizationValue(title)), "\(id)")
        }
    }

    /// 나의 단어장은 주제 통계에서 미분류로 묶인다
    @Test func topicTitleFallsBackToUnknownForMyBookAndUnknownValues() {
        for id in ["myBook", "unknown", "new-topic", "", nil] {
            #expect(BookTopic.title(id) == unknown, "\(id)")
        }
    }

    @Test func partTitleNamesEachPartOfSpeech() {
        let expected = ["noun": "명사", "verb": "동사", "adj": "형용사", "adv": "부사"]
        for (id, title) in expected {
            #expect(PartOfSpeech.title(id) == String(localized: String.LocalizationValue(title)), "\(id)")
        }
    }

    @Test func partTitleFallsBackToUnknown() {
        for id in ["unknown", "new-part", "", nil] {
            #expect(PartOfSpeech.title(id) == unknown, "\(id)")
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
