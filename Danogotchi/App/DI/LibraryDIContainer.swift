import ComposableArchitecture
import Foundation

final class LibraryDIContainer {
    private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    /// 이 흐름의 클라이언트 live 값 설치
    func installLiveClients(into _: inout DependencyValues) {}

    func makeLibraryViewModel() -> LibraryViewModel {
        LibraryViewModel(
            fetchVocabBooksUseCase: DefaultFetchVocabBooksUseCase(
                vocabBookRepository: dependencies.vocabBookRepository,
                remoteVocabBookRepository: dependencies.makeRemoteVocabBookRepository()
            ),
            reportError: dependencies.reportError
        )
    }

    func makeVocabDetailViewModel(key: VocabBookKey) -> VocabBookDetailViewModel {
        VocabBookDetailViewModel(
            key: key,
            fetchVocabsUseCase: dependencies.makeFetchVocabsUseCase(),
            toggleSaveVocabUseCase: dependencies.makeToggleSaveVocabUseCase(),
            deleteVocabUseCase: DefaultDeleteVocabUseCase(vocabRepository: dependencies.makeVocabRepository()),
            setActiveBookUseCase: dependencies.makeSetActiveBookUseCase(),
            isActiveBookUseCase: DefaultIsActiveBookUseCase(vocabBookRepository: dependencies.vocabBookRepository),
            reportError: dependencies.reportError
        )
    }

    func makeAddVocabViewModel(editingVocab: Vocab? = nil) -> AddVocabViewModel {
        AddVocabViewModel(
            addVocabUseCase: DefaultAddVocabUseCase(
                vocabBookRepository: dependencies.vocabBookRepository,
                analytics: dependencies.analytics
            ),
            updateVocabUseCase: DefaultUpdateVocabUseCase(vocabRepository: dependencies.makeVocabRepository()),
            editingVocab: editingVocab
        )
    }
}
