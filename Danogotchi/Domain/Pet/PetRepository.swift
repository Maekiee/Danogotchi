import Foundation

@MainActor
protocol PetRepository: Sendable {
    /// 펫 저장, 이미 있으면 기존 펫 반환
    func createPet(_ pet: Pet) throws -> Pet
    func readPet() throws -> Pet?
    func updatePet(_ pet: Pet) throws
    /// 경험치만 추가, 더한 뒤의 경험치 반환
    @discardableResult
    func addExperience(_ amount: Int) throws -> Int
}
