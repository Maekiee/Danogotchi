import Core
import CoreData
import Domain
import Foundation

@MainActor
public final class DefaultPetRepository {
    private let context: NSManagedObjectContext

    public init(context: NSManagedObjectContext) {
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
    public func createPet(_ pet: Pet) throws -> Pet {
        try DomainError.wrappingStorage {
            if let existing = try fetchPetEntity() { return existing.toDomain() }

            let petEntity = PetEntity(context: context)
            petEntity.apply(pet)

            try context.saveOrRollback()

            return petEntity.toDomain()
        }
    }

    public func readPet() throws -> Pet? {
        try DomainError.wrappingStorage { try fetchPetEntity()?.toDomain() }
    }

    public func updatePet(_ pet: Pet) throws {
        try DomainError.wrappingStorage {
            guard let petEntity = try fetchPetEntity() else { throw PersistenceError.entityNotFound }
            petEntity.apply(pet)
            try context.saveOrRollback()
        }
    }
}
