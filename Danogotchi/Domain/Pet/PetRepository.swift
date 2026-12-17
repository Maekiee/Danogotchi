import Foundation

@MainActor
protocol PetRepository: Sendable {
    func createPet(_ pet: Pet) throws -> Pet?
    func readPet() throws -> Pet?
    func updatePet(_ pet: Pet) throws
    func addExperience(_ amount: Int) throws -> Int?
}
