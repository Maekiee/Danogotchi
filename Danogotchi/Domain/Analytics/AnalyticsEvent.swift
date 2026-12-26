import Foundation

/// spec 이벤트 목록, 이름·속성 키 변경 시 지난 데이터와 이어지지 않음
public enum AnalyticsEvent: Equatable, Sendable {
    case interestSelected(topic: BookTopic)
    case themeSaved(source: ThemeSource)
    case petCreated(type: PetType)
    case quizStarted(wordCount: Int)
    case quizCompleted(total: Int, correct: Int)
    case vocabAdded(partOfSpeech: PartOfSpeech)
    case recommendedVocabToggled(isSaved: Bool)
    case vocabBookToggled(key: VocabBookKey, isActive: Bool)
    case petCared(stat: PetCareStat)
    case petLeveledUp(level: Int)
    case petRevived
    case studyReminderToggled(isEnabled: Bool)
    case appearanceModeChanged(mode: AppearanceMode)

    public enum ThemeSource: String, Sendable {
        case search
        case photo
    }

    public var name: String {
        switch self {
        case .interestSelected: "interest_selected"
        case .themeSaved: "theme_saved"
        case .petCreated: "pet_created"
        case .quizStarted: "quiz_started"
        case .quizCompleted: "quiz_completed"
        case .vocabAdded: "vocab_added"
        case .recommendedVocabToggled: "recommended_vocab_toggled"
        case .vocabBookToggled: "vocab_book_toggled"
        case .petCared: "pet_cared"
        case .petLeveledUp: "pet_leveled_up"
        case .petRevived: "pet_revived"
        case .studyReminderToggled: "study_reminder_toggled"
        case .appearanceModeChanged: "appearance_mode_changed"
        }
    }

    public var properties: [String: AnyHashable] {
        switch self {
        case let .interestSelected(topic):
            ["topic": topic.rawValue]
        case let .themeSaved(source):
            ["source": source.rawValue]
        case let .petCreated(type):
            ["pet_type": type.rawValue]
        case let .quizStarted(wordCount):
            ["word_count": wordCount]
        case let .quizCompleted(total, correct):
            ["total": total, "correct": correct, "accuracy": total > 0 ? Int((Double(correct) * 100 / Double(total)).rounded()) : 0]
        case let .vocabAdded(partOfSpeech):
            ["part_of_speech": partOfSpeech.rawValue]
        case let .recommendedVocabToggled(isSaved):
            ["is_saved": isSaved]
        case let .vocabBookToggled(key, isActive):
            ["book": key.id, "is_active": isActive]
        case let .petCared(stat):
            ["stat": stat.rawValue]
        case let .petLeveledUp(level):
            ["level": level]
        case .petRevived:
            [:]
        case let .studyReminderToggled(isEnabled):
            ["is_enabled": isEnabled]
        case let .appearanceModeChanged(mode):
            ["mode": String(describing: mode)]
        }
    }
}
