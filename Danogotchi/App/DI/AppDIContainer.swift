import ComposableArchitecture
import Foundation
import OSLog

/// Composition Root, 앱 스코프 인스턴스 생성과 클라이언트 live 값 설치
@MainActor
final class AppDIContainer {
    private let dependencies: AppDependencies
    private let databasePreparer: DatabasePreparing

    var screenSize: ScreenSize { dependencies.screenSize }

    init(
        databasePreparer: DatabasePreparing? = nil,
        reportError: @escaping @Sendable (Error) -> Void = { CrashReporter.record($0) }
    ) {
        let coreDataStack = CoreDataStack(
            modelName: "Model",
            willLoadStore: { url, model in
                try DatabasePreparationError.tagging(.preflight) {
                    try StudyStatsMigration.preflight(storeURL: url, destinationModel: model)
                }
            },
            didLoadStore: { context in
                try DatabasePreparationError.tagging(.backfill) {
                    try StudyStatsMigration.backfillIfNeeded(context: context)
                }
            }
        )
        let apiClient = DefaultApiClient()
        var remoteVocabBookRepository: RemoteVocabBookRepository = FirestoreVocabBookRepository()
        var searchThemeRepository: SearchThemeRepository = DefaultSearchThemeRepository(apiClient: apiClient)
        var makeFetchCurrentWeatherUseCase: @MainActor @Sendable () -> FetchCurrentWeatherUseCase = { [apiClient] in
            DefaultFetchCurrentWeatherUseCase(
                locationProvider: DeviceLocationProvider(),
                weatherRepository: DefaultWeatherRepository(apiClient: apiClient)
            )
        }
        #if DEBUG
            remoteVocabBookRepository = UITestingSupport.makeRemoteVocabBookRepositoryIfRequested() ?? remoteVocabBookRepository
            searchThemeRepository = UITestingSupport.makeSearchThemeRepositoryIfRequested() ?? searchThemeRepository
            if let useCase = UITestingSupport.makeFetchCurrentWeatherUseCaseIfRequested() { makeFetchCurrentWeatherUseCase = { useCase } }
        #endif
        dependencies = AppDependencies(
            screenSize: ScreenSize(),
            coreDataStack: coreDataStack,
            apiClient: apiClient,
            speechSynthesizer: SystemSpeechSynthesizer(),
            themeImageStorage: ImageFileStorage(directoryName: "ThemeImage"),
            userSettingsRepository: DefaultUserSettingsRepository(),
            vocabBookRepository: DefaultVocabBookRepository(context: coreDataStack.viewContext),
            petRepository: DefaultPetRepository(context: coreDataStack.viewContext),
            remoteVocabBookRepository: remoteVocabBookRepository,
            searchThemeRepository: searchThemeRepository,
            makeFetchCurrentWeatherUseCase: makeFetchCurrentWeatherUseCase,
            appearanceApplier: WindowAppearanceApplier(),
            analytics: DefaultAnalyticsTracker(),
            reportError: reportError
        )
        self.databasePreparer = databasePreparer ?? CoreDataPreparer(stack: coreDataStack)
    }

    /// shortcut: DB 준비 직후 한 번만 설정, 세션 중 단어 수·펫 변화 미반영, 필요 시 저장 지점에서 갱신
    private func recordStoreContextForCrashReports() {
        do {
            let vocabCount = try dependencies.makeVocabRepository().countAllVocabs()
            CrashReporter.setValue(CrashContext.vocabCountBucket(vocabCount), for: .vocabCountBucket)
            let pet = try dependencies.petRepository.readPet()
            CrashReporter.setValue(CrashContext.petStage(pet, now: Date()), for: .petStage)
        } catch {
            AppLogger.database.failure("크래시 맥락 읽기 실패", error)
        }
    }

    func makeAppearanceModeUseCase() -> AppearanceModeUseCase {
        dependencies.makeAppearanceModeUseCase()
    }

    func installLiveClients(into values: inout DependencyValues) {
        dependencies.installLiveClients(into: &values)
        values.appClient = .live(
            databasePreparer: databasePreparer,
            recordStoreContext: { [self] in recordStoreContextForCrashReports() },
            studyReminderUseCase: dependencies.makeStudyReminderUseCase(),
            onboardingProgressUseCase: dependencies.makeOnboardingProgressUseCase(),
            reportError: dependencies.reportError
        )
    }
}

#if DEBUG
    extension AppDIContainer {
        /// UI 테스트 전용, 여행 단어장 학습 중인 메인 화면 상태 생성
        func seedMainFlowForUITesting() throws {
            try seedThemeSelectedForUITesting()
            _ = try DefaultCreatePetUseCase(petRepository: dependencies.petRepository, analytics: NoopAnalyticsTracker()).execute(
                type: .sprout,
                name: "테스트"
            )
        }

        /// UI 테스트 전용, 관심사·테마만 고른 상태 생성(펫 없음)
        func seedThemeSelectedForUITesting() throws {
            try databasePreparer.prepareIfNeeded()
            let travel = VocabBookKey(topic: .travel, level: .a1)
            _ = try dependencies.vocabBookRepository.importBook(
                key: travel, vocabs: UITestingSupport.vocabs(key: travel), isActive: true
            )
            dependencies.userSettingsRepository.currentThemeImageFileName = "ui-test-theme.png"
        }

        /// UI 테스트 전용, 주어진 이미지를 배경 테마로 저장
        func seedThemeImageForUITesting(_ data: Data) throws {
            let fileName = "ui-test-solid-theme.png"
            try dependencies.themeImageStorage.save(data, fileName: fileName)
            dependencies.userSettingsRepository.currentThemeImageFileName = fileName
        }

        /// UI 테스트 전용, 레벨업 가능한 경험치 상태 생성
        func seedPetLevelUpReadyForUITesting() throws {
            let repository = dependencies.petRepository
            guard let pet = try repository.readPet() else { throw CocoaError(.coderValueNotFound) }
            _ = try repository.addExperience(Pet.requiredExperience(level: pet.level) - pet.experience)
        }

        /// UI 테스트 전용, 펫 사망 상태 생성
        func seedDeadPetForUITesting() throws {
            let repository = dependencies.petRepository
            guard var pet = try repository.readPet() else { throw CocoaError(.coderValueNotFound) }
            pet.state.hp = 0
            try repository.updatePet(pet)
        }
    }
#endif
