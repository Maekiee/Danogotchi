import CoreData

@objc(LearningHistoryEntity)
class LearningHistoryEntity: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var isCorrect: Bool
    @NSManaged var createAt: Date?
    @NSManaged var vocab: VocabEntity?
    @NSManaged var vocabId: UUID?
    @NSManaged var sourceWordIdSnapshot: UUID?
    @NSManaged var wordSnapshot: String?
    @NSManaged var meaningSnapshot: String?
    @NSManaged var topicSnapshot: String?
    @NSManaged var partOfSpeechSnapshot: String?
    @NSManaged var questionIndex: NSNumber?
    @NSManaged var session: QuizSessionEntity?

    @nonobjc class func fetchRequest() -> NSFetchRequest<LearningHistoryEntity> {
        NSFetchRequest<LearningHistoryEntity>(entityName: "LearningHistoryEntity")
    }
}
