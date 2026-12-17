import CoreData
import Foundation

@MainActor
final class DefaultPetRepository {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    /// 가장 오래된 펫 한 마리 조회
    private func fetchPetEntity() throws -> PetEntity? {
        let request = PetEntity.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(key: "createAt", ascending: true)
        ]
        request.fetchLimit = 1

        return try context.fetch(request).first
    }
}

extension DefaultPetRepository: PetRepository {
    /// 전달받은 Pet을 그대로 저장
    func createPet(_ pet: Pet) throws -> Pet? {
        if let existing = try fetchPetEntity() { return existing.toDomain() }

        let petEntity = PetEntity(context: context)
        petEntity.apply(pet)

        try context.saveOrRollback()

        return petEntity.toDomain()
    }

    func readPet() throws -> Pet? {
        try fetchPetEntity()?.toDomain()
    }

    func updatePet(_ pet: Pet) throws {
        guard let petEntity = try fetchPetEntity() else { throw PersistenceError.entityNotFound }
        petEntity.apply(pet)
        try context.saveOrRollback()
    }

    /// 경험치만 추가, 다른 필드 변경 없음
    func addExperience(_ amount: Int) throws -> Int? {
        guard let petEntity = try fetchPetEntity() else { throw PersistenceError.entityNotFound }
        petEntity.totalExperience += Int64(amount)
        try context.saveOrRollback()

        return Int(petEntity.totalExperience)
    }
}
