import Domain
import Foundation

enum StudyStatsDestination: Equatable, Sendable {
    case stats
    case words([VocabStats])
    case word(VocabStats, isDaily: Bool)
}
