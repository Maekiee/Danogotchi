import CoreData

@objc(PetEntity)
class PetEntity: NSManagedObject {
    @NSManaged var cleanliness: Double
    @NSManaged var createAt: Date?
    @NSManaged var fun: Double
    @NSManaged var hp: Double
    @NSManaged var hydration: Double
    @NSManaged var id: UUID?
    @NSManaged var level: Int64
    @NSManaged var name: String?
    @NSManaged var satiety: Double
    @NSManaged var stateUpdatedAt: Date?
    @NSManaged var totalExperience: Int64
    @NSManaged var type: String?

    @nonobjc class func fetchRequest() -> NSFetchRequest<PetEntity> {
        NSFetchRequest<PetEntity>(entityName: "PetEntity")
    }
}
