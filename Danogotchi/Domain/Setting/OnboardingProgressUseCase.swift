import Foundation

/// 온보딩 재진입 분기 전용, 펫 정산·저장 없음
protocol OnboardingProgressUseCase {
    var hasSelectedTheme: Bool { get }
    /// 테마 선택·펫 생성 완료 여부
    func isComplete() throws -> Bool
}

final class DefaultOnboardingProgressUseCase: OnboardingProgressUseCase {
    private let userSettings: UserSettingsRepository
    private let petRepository: PetRepository

    init(userSettings: UserSettingsRepository, petRepository: PetRepository) {
        self.userSettings = userSettings
        self.petRepository = petRepository
    }

    var hasSelectedTheme: Bool {
        return userSettings.hasSelectedTheme
    }

    func isComplete() throws -> Bool {
        return try hasSelectedTheme && petRepository.readPet() != nil
    }
}
