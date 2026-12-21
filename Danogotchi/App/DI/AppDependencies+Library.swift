import ComposableArchitecture
import Foundation

extension AppDependencies {
    /// 단어장 흐름의 클라이언트 live 값 설치
    func installLibraryClients(into values: inout DependencyValues) {
        values.libraryClient = .live(
            useCase: DefaultFetchVocabBooksUseCase(
                vocabBookRepository: vocabBookRepository,
                remoteVocabBookRepository: remoteVocabBookRepository
            ),
            reportError: reportError
        )
        values.vocabBookDetailClient = .live(
            fetchVocabsUseCase: makeFetchVocabsUseCase(),
            toggleSaveVocabUseCase: makeToggleSaveVocabUseCase(),
            deleteVocabUseCase: DefaultDeleteVocabUseCase(vocabRepository: makeVocabRepository()),
            setActiveBookUseCase: makeSetActiveBookUseCase(),
            isActiveBookUseCase: DefaultIsActiveBookUseCase(vocabBookRepository: vocabBookRepository),
            reportError: reportError
        )
        values.addVocabClient = .live(
            addVocabUseCase: DefaultAddVocabUseCase(
                vocabBookRepository: vocabBookRepository,
                analytics: analytics
            ),
            updateVocabUseCase: DefaultUpdateVocabUseCase(vocabRepository: makeVocabRepository())
        )
    }
}
