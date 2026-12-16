import ComposableArchitecture
import Foundation

/// 단어장 흐름의 클라이언트 조립
@MainActor
final class LibraryDIContainer {
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    /// 이 흐름의 클라이언트 live 값 설치
    func installLiveClients(into values: inout DependencyValues) {
        values.libraryClient = .live(
            useCase: DefaultFetchVocabBooksUseCase(
                vocabBookRepository: dependencies.vocabBookRepository,
                remoteVocabBookRepository: dependencies.makeRemoteVocabBookRepository()
            ),
            reportError: dependencies.reportError
        )
        values.vocabBookDetailClient = .live(
            fetchVocabsUseCase: dependencies.makeFetchVocabsUseCase(),
            toggleSaveVocabUseCase: dependencies.makeToggleSaveVocabUseCase(),
            deleteVocabUseCase: DefaultDeleteVocabUseCase(vocabRepository: dependencies.makeVocabRepository()),
            setActiveBookUseCase: dependencies.makeSetActiveBookUseCase(),
            isActiveBookUseCase: DefaultIsActiveBookUseCase(vocabBookRepository: dependencies.vocabBookRepository),
            reportError: dependencies.reportError
        )
        values.addVocabClient = .live(
            addVocabUseCase: DefaultAddVocabUseCase(
                vocabBookRepository: dependencies.vocabBookRepository,
                analytics: dependencies.analytics
            ),
            updateVocabUseCase: DefaultUpdateVocabUseCase(vocabRepository: dependencies.makeVocabRepository())
        )
    }
}
