#if DEBUG
    import ConcurrencyExtras
    import Foundation
    import IssueReporting

    @MainActor
    struct MockPetRepository: PetRepository {
        var createPetHandler: @MainActor @Sendable (Pet) throws -> Pet = { _ in
            reportIssue("PetRepository.createPet is unimplemented")
            throw UnimplementedError()
        }

        var readPetHandler: @MainActor @Sendable () throws -> Pet? = {
            reportIssue("PetRepository.readPet is unimplemented")
            throw UnimplementedError()
        }

        var updatePetHandler: @MainActor @Sendable (Pet) throws -> Void = { _ in
            reportIssue("PetRepository.updatePet is unimplemented")
            throw UnimplementedError()
        }

        var addExperienceHandler: @MainActor @Sendable (Int) throws -> Int = { _ in
            reportIssue("PetRepository.addExperience is unimplemented")
            throw UnimplementedError()
        }

        let addExperienceCalls = LockIsolated<[Int]>([])

        func createPet(_ pet: Pet) throws -> Pet {
            try createPetHandler(pet)
        }

        func readPet() throws -> Pet? {
            try readPetHandler()
        }

        func updatePet(_ pet: Pet) throws {
            try updatePetHandler(pet)
        }

        func addExperience(_ amount: Int) throws -> Int {
            addExperienceCalls.withValue { $0.append(amount) }
            return try addExperienceHandler(amount)
        }
    }
#endif
