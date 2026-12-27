import Domain
import Foundation

public enum StudyStatsDestination: Equatable, Sendable {
    case stats
    case words([VocabStats])
    case word(VocabStats, isDaily: Bool)
}
