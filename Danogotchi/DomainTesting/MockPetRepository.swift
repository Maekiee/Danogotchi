#if DEBUG
    import Domain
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

        func createPet(_ pet: Pet) throws -> Pet {
            try createPetHandler(pet)
        }

        func readPet() throws -> Pet? {
            try readPetHandler()
        }

        func updatePet(_ pet: Pet) throws {
            try updatePetHandler(pet)
        }
    }
#endif
