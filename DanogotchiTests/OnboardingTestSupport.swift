import ComposableArchitecture
import CoreData
@testable import Danogotchi
import Foundation

/// 실제 유스케이스를 인메모리 Core Data에 올린 온보딩 클라이언트와 그 저장소들
@MainActor
final class OnboardingTestEnvironment {
    let context = makeFailingSaveContext()
    let books: DefaultVocabBookRepository
    let pets: DefaultPetRepository
    let remote = ControlledRemoteVocabBookRepository()
    let settings = TestUserSettings()
    let reportCount = LockIsolated(0)

    init() {
        books = DefaultVocabBookRepository(context: context)
        pets = DefaultPetRepository(context: context)
    }

    var client: OnboardingClient {
        .live(
            selectInterestUseCase: DefaultSelectInterestUseCase(
                setActiveBookUseCase: DefaultSetActiveBookUseCase(
                    vocabBookRepository: books, remoteVocabBookRepository: remote, analytics: NoopAnalyticsTracker()
                ),
                vocabBookRepository: books,
                analytics: NoopAnalyticsTracker()
            ),
            createPetUseCase: DefaultCreatePetUseCase(petRepository: pets, analytics: NoopAnalyticsTracker()),
            progressUseCase: DefaultOnboardingProgressUseCase(userSettings: settings, petRepository: pets),
            reportError: { [reportCount] _ in reportCount.withValue { $0 += 1 } }
        )
    }
}
