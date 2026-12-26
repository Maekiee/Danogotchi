import CoreData

@objc(VocabBookEntity)
class VocabBookEntity: NSManagedObject {
    @NSManaged var bookType: String?
    @NSManaged var createAt: Date?
    @NSManaged var id: UUID?
    @NSManaged var isActive: Bool
    @NSManaged var level: String?
    @NSManaged var title: String?
    @NSManaged var vocabs: NSSet?

    @objc(addVocabsObject:)
    @NSManaged func addToVocabs(_ value: VocabEntity)

    @nonobjc class func fetchRequest() -> NSFetchRequest<VocabBookEntity> {
        NSFetchRequest<VocabBookEntity>(entityName: "VocabBookEntity")
    }
}
