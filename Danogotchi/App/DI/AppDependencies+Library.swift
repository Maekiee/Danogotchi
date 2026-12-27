import ComposableArchitecture
import Domain
import FeatureLibrary
import Foundation

extension AppDependencies {
    /// 단어장 흐름의 클라이언트 live 값 설치
    func installLibraryClients(into values: inout DependencyValues) {
        values.libraryClient = .live(
            fetchVocabBooksUseCase: DefaultFetchVocabBooksUseCase(vocabBookRepository: vocabBookRepository),
            fetchRemoteVocabBooksUseCase: DefaultFetchRemoteVocabBooksUseCase(
                remoteVocabBookRepository: remoteVocabBookRepository
            ),
            observeActiveBookUseCase: makeObserveActiveBookUseCase(),
            reportError: reportError
        )
        values.vocabBookDetailClient = .live(
            fetchBookVocabsUseCase: DefaultFetchBookVocabsUseCase(
                vocabBookRepository: vocabBookRepository,
                remoteVocabBookRepository: remoteVocabBookRepository,
                learningHistoryRepository: makeLearningHistoryRepository()
            ),
            toggleSaveVocabUseCase: makeToggleSaveVocabUseCase(),
            deleteVocabUseCase: DefaultDeleteVocabUseCase(vocabRepository: makeVocabRepository()),
            setActiveBookUseCase: makeSetActiveBookUseCase(),
            isActiveBookUseCase: DefaultIsActiveBookUseCase(vocabBookRepository: vocabBookRepository),
            reportError: reportError
        )
        values.addVocabClient = .live(
            addVocabUseCase: DefaultAddVocabUseCase(
                vocabBookRepository: vocabBookRepository,
                analytics: analytics,
                makeID: UUID.init,
                now: Date.init
            ),
            updateVocabUseCase: DefaultUpdateVocabUseCase(vocabRepository: makeVocabRepository()),
            reportError: reportError
        )
    }
}
