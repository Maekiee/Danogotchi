import Foundation

@MainActor
public protocol PetRepository: Sendable {
    /// 펫 저장, 이미 있으면 기존 펫 반환
    func createPet(_ pet: Pet) throws -> Pet
    func readPet() throws -> Pet?
    func updatePet(_ pet: Pet) throws
}
