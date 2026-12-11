@testable import Danogotchi
import Foundation
import Testing

/// spec 이벤트 표의 이름·속성과 같은지 확인
final class AnalyticsEventTests {
    @Test func namesAndPropertiesMatchSpec() {
        let cases: [(AnalyticsEvent, String, [String: AnyHashable])] = [
            (.interestSelected(topic: .travel), "interest_selected", ["topic": "travel"]),
            (.themeSaved(source: .search), "theme_saved", ["source": "search"]),
            (.themeSaved(source: .photo), "theme_saved", ["source": "photo"]),
            (.petCreated(type: .sprout), "pet_created", ["pet_type": "sprout"]),
            (.quizStarted(wordCount: 20), "quiz_started", ["word_count": 20]),
            (.quizCompleted(total: 20, correct: 15), "quiz_completed", ["total": 20, "correct": 15, "accuracy": 75]),
            (.vocabAdded(partOfSpeech: .noun), "vocab_added", ["part_of_speech": "noun"]),
            (.recommendedVocabToggled(isSaved: true), "recommended_vocab_toggled", ["is_saved": true]),
            (
                .vocabBookToggled(key: VocabBookKey(topic: .travel, level: .a1), isActive: false),
                "vocab_book_toggled",
                ["book": "travel_A1", "is_active": false]
            ),
            (.petCared(stat: .hydration), "pet_cared", ["stat": "hydration"]),
            (.petLeveledUp(level: 3), "pet_leveled_up", ["level": 3]),
            (.petRevived, "pet_revived", [:]),
            (.studyReminderToggled(isEnabled: true), "study_reminder_toggled", ["is_enabled": true]),
            (.appearanceModeChanged(mode: .dark), "appearance_mode_changed", ["mode": "dark"])
        ]

        for (event, name, properties) in cases {
            #expect(event.name == name)
            #expect(event.properties == properties, Comment(rawValue: name))
        }
    }

    @Test func quizCompletedAccuracyIsZeroWithoutQuestions() {
        #expect(AnalyticsEvent.quizCompleted(total: 0, correct: 0).properties["accuracy"] == AnyHashable(0))
    }

    @Test func quizCompletedAccuracyRoundsLikeStudyStats() {
        #expect(AnalyticsEvent.quizCompleted(total: 3, correct: 2).properties["accuracy"] == AnyHashable(67))
    }
}
