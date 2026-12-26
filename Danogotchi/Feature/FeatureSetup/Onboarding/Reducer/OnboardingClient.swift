import ComposableArchitecture
import Domain
import Foundation

/// viewContext 저장소를 쓰므로 메인에서 실행
@DependencyClient
public struct OnboardingClient: Sendable {
    var selectInterest: @MainActor @Sendable (_ topic: BookTopic) async throws -> Void
    var createPet: @MainActor @Sendable (_ type: PetType, _ name: String) throws -> Void
    var fetchProgress: @MainActor @Sendable () throws -> OnboardingProgress
    var reportError: @Sendable (Error) -> Void
}

extension OnboardingClient: TestDependencyKey {
    public static let testValue = Self()
}

extension OnboardingClient {
    public static func live(
        selectInterestUseCase: SelectInterestUseCase,
        createPetUseCase: CreatePetUseCase,
        fetchOnboardingProgressUseCase: FetchOnboardingProgressUseCase,
        reportError: @escaping @Sendable (Error) -> Void
    ) -> Self {
        Self(
            selectInterest: { try await selectInterestUseCase.execute(topic: $0) },
            createPet: { _ = try createPetUseCase.execute(type: $0, name: $1) },
            fetchProgress: { try fetchOnboardingProgressUseCase.execute() },
            reportError: reportError
        )
    }
}

extension DependencyValues {
    public var onboardingClient: OnboardingClient {
        get { self[OnboardingClient.self] }
        set { self[OnboardingClient.self] = newValue }
    }
}
