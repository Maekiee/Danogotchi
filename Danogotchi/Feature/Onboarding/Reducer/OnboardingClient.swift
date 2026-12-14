import ComposableArchitecture
import Foundation

/// viewContext 저장소를 쓰므로 메인에서 실행
@DependencyClient
struct OnboardingClient {
    /// 고른 주제의 단어장을 받아 학습중으로 둔다
    var selectInterest: @MainActor @Sendable (_ topic: BookTopic) async throws -> Void
    var createPet: @MainActor @Sendable (_ type: PetType, _ name: String) throws -> Void
    /// 테마 선택과 펫 생성이 모두 끝났는지
    var isComplete: @MainActor @Sendable () throws -> Bool
    var reportError: @Sendable (Error) -> Void
}

extension OnboardingClient: TestDependencyKey {
    static let testValue = Self()
}

extension OnboardingClient {
    static func live(
        selectInterestUseCase: SelectInterestUseCase,
        createPetUseCase: CreatePetUseCase,
        progressUseCase: OnboardingProgressUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            selectInterest: { try await selectInterestUseCase.execute(topic: $0) },
            createPet: { type, name in
                guard try createPetUseCase.execute(type: type, name: name) != nil else {
                    throw PersistenceError.entityNotFound
                }
            },
            isComplete: { try progressUseCase.isComplete() },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    var onboardingClient: OnboardingClient {
        get { self[OnboardingClient.self] }
        set { self[OnboardingClient.self] = newValue }
    }
}
