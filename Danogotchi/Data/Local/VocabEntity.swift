import CoreData

@objc(VocabEntity)
class VocabEntity: NSManagedObject {
    @NSManaged var bookType: String?
    @NSManaged var createAt: Date?
    @NSManaged var id: UUID?
    @NSManaged var level: String?
    @NSManaged var meaning: String?
    @NSManaged var partOfSpeech: String?
    @NSManaged var sourceWordId: UUID?
    @NSManaged var originalTopic: String?
    @NSManaged var word: String?
    @NSManaged var histories: NSSet?
    @NSManaged var vocabBook: VocabBookEntity?

    @nonobjc class func fetchRequest() -> NSFetchRequest<VocabEntity> {
        NSFetchRequest<VocabEntity>(entityName: "VocabEntity")
    }
}
