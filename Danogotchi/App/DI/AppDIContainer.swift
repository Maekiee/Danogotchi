import ComposableArchitecture
import Core
import Data
import Domain
import FeatureMain
import Foundation
import Util
import Vendor

/// Composition Root, 앱 스코프 인스턴스 생성과 클라이언트 live 값 설치
@MainActor
final class AppDIContainer {
    private let dependencies: AppDependencies
    private let databasePreparer: DatabasePreparing

    var screenSize: ScreenSize { dependencies.screenSize }

    init(
        databasePreparer: DatabasePreparing? = nil,
        reportError: @escaping @Sendable (Error) -> Void = { CrashReporter.record(CrashReportPolicy.unwrapped($0)) }
    ) {
        let coreDataStack = CoreDataStack(
            name: "Model",
            model: StoreModel.model,
            willLoadStore: { url in
                try DatabasePreparationError.tagging(.preflight) {
                    try StudyStatsMigration.preflight(storeURL: url, destinationModel: StoreModel.model)
                }
            },
            didLoadStore: { context in
                try DatabasePreparationError.tagging(.backfill) {
                    try StudyStatsMigration.backfillIfNeeded(context: context)
                }
            }
        )
        let apiClient = DefaultApiClient()
        var remoteVocabBookRepository: RemoteVocabBookRepository = DefaultRemoteVocabBookRepository()
        var searchThemeRepository: SearchThemeRepository = DefaultSearchThemeRepository(apiClient: apiClient)
        #if DEBUG
            remoteVocabBookRepository = UITestingSupport.makeRemoteVocabBookRepositoryIfRequested() ?? remoteVocabBookRepository
            searchThemeRepository = UITestingSupport.makeSearchThemeRepositoryIfRequested() ?? searchThemeRepository
        #endif
        dependencies = AppDependencies(
            screenSize: ScreenSize(),
            coreDataStack: coreDataStack,
            apiClient: apiClient,
            speechSynthesizer: DefaultSpeechSynthesizer(),
            themeImageStorage: ImageFileStorage(directoryName: "ThemeImage"),
            userSettingsRepository: DefaultUserSettingsRepository(),
            vocabBookRepository: DefaultVocabBookRepository(context: coreDataStack.viewContext),
            petRepository: DefaultPetRepository(context: coreDataStack.viewContext),
            remoteVocabBookRepository: remoteVocabBookRepository,
            searchThemeRepository: searchThemeRepository,
            appearanceApplier: DefaultAppearanceApplier(),
            analytics: DefaultAnalyticsTracker(),
            reportError: reportError
        )
        self.databasePreparer = databasePreparer ?? DefaultDatabasePreparer(stack: coreDataStack)
    }

    /// shortcut: DB 준비 직후 한 번만 설정, 세션 중 단어 수·펫 변화 미반영, 필요 시 저장 지점에서 갱신
    private func recordStoreContextForCrashReports() throws {
        let vocabCount = try dependencies.makeVocabRepository().countAllVocabs()
        CrashReporter.setValue(CrashContext.vocabCountBucket(vocabCount), for: .vocabCountBucket)
        let pet = try dependencies.petRepository.readPet()
        CrashReporter.setValue(CrashContext.petStage(pet, now: Date()), for: .petStage)
    }

    func makeApplySavedAppearanceModeUseCase() -> ApplySavedAppearanceModeUseCase {
        DefaultApplySavedAppearanceModeUseCase(
            userSettings: dependencies.userSettingsRepository,
            applier: dependencies.appearanceApplier
        )
    }

    func installLiveClients(into values: inout DependencyValues) {
        dependencies.installLiveClients(into: &values)
        values.appClient = .live(
            prepareDatabaseUseCase: DefaultPrepareDatabaseUseCase(databasePreparer: databasePreparer),
            fetchOnboardingProgressUseCase: dependencies.makeFetchOnboardingProgressUseCase(),
            refreshStudyReminderUseCase: dependencies.makeRefreshStudyReminderUseCase(),
            recordStoreContext: recordStoreContextForCrashReports,
            reportError: dependencies.reportError
        )
    }
}

#if DEBUG
    extension AppDIContainer {
        /// UI 테스트 전용, 여행 단어장 학습 중인 메인 화면 상태 생성
        func seedMainFlowForUITesting() throws {
            try seedThemeSelectedForUITesting()
            _ = try dependencies.petRepository.createPet(.newborn(id: UUID(), type: .sprout, name: "테스트", now: Date()))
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
            guard var pet = try repository.readPet() else { throw CocoaError(.coderValueNotFound) }
            pet.experience = Pet.requiredExperience(level: pet.level)
            try repository.updatePet(pet)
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
