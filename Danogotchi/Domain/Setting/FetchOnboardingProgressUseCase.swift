import Foundation

@MainActor
protocol FetchOnboardingProgressUseCase: Sendable {
    /// 테마 선택·펫 생성 여부로 이어서 할 단계 판단, 펫 정산·저장 없음
    func execute() throws -> OnboardingProgress
}

struct DefaultFetchOnboardingProgressUseCase: FetchOnboardingProgressUseCase {
    let userSettings: UserSettingsRepository
    let petRepository: PetRepository

    func execute() throws -> OnboardingProgress {
        guard userSettings.hasSelectedTheme else { return .needsTheme }
        return try petRepository.readPet() == nil ? .needsPet : .completed
    }
}
