import CoreData
import Domain

@objc(QuizSessionEntity)
class QuizSessionEntity: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var startedAt: Date?
    @NSManaged var questionCount: Int64
    @NSManaged var histories: NSSet?

    @nonobjc class func fetchRequest() -> NSFetchRequest<QuizSessionEntity> {
        NSFetchRequest<QuizSessionEntity>(entityName: "QuizSessionEntity")
    }

    func toDomain() throws -> QuizSession {
        guard let id, let startedAt else {
            throw StudyStatsDataError.invalidRecord
        }
        return QuizSession(id: id, startedAt: startedAt, questionCount: Int(questionCount))
    }
}
