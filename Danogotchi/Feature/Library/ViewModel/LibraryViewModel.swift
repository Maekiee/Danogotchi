import Foundation
import OSLog
import RxSwift
import RxCocoa

final class LibraryViewModel: BaseViewModel {
    private let disposeBag = DisposeBag()
    private let fetchVocabBooksUseCase: FetchVocabBooksUseCase
    private let reportError: (Error) -> Void
    private var remoteBooksTask: Task<Void, Never>?

    init(fetchVocabBooksUseCase: FetchVocabBooksUseCase, reportError: @escaping (Error) -> Void) {
        self.fetchVocabBooksUseCase = fetchVocabBooksUseCase
        self.reportError = reportError
    }

    deinit {
        remoteBooksTask?.cancel()
    }

    struct Input {
        let viewWillAppear: Observable<Void>
    }

    struct Output {
        let bookItems: Driver<[VocabBookCardInfo]>
        let alertMessage: Signal<String>
    }

    func transform(input: Input) -> Output {
        let bookItems = BehaviorRelay<[VocabBookCardInfo]>(value: [])
        let alertMessage = PublishRelay<String>()
        let remoteBooks = BehaviorRelay<[RemoteVocabBook]?>(value: nil)
        let isFetchingRemoteBooks = BehaviorRelay<Bool>(value: false)

        let activeBookChanged = Observable.onMain { [fetchVocabBooksUseCase] in fetchVocabBooksUseCase.activeBookChanged }

        Observable.merge(
            input.viewWillAppear,
            activeBookChanged,
            remoteBooks.skip(1).map { _ in }
        )
        .bind(with: self) { owner, _ in
            do {
                bookItems.accept(try owner.fetchVocabBooksUseCase.execute(remoteBooks: remoteBooks.value ?? []))
            } catch {
                owner.reportError(error)
                alertMessage.accept(String(localized: "단어장을 불러오지 못했어요. 다시 시도해주세요."))
            }
        }
        .disposed(by: disposeBag)

        input.viewWillAppear
            .filter { remoteBooks.value == nil && !isFetchingRemoteBooks.value }
            .bind(with: self) { owner, _ in
                isFetchingRemoteBooks.accept(true)
                let useCase = owner.fetchVocabBooksUseCase
                let reportError = owner.reportError
                owner.remoteBooksTask = Task { @MainActor in
                    defer { isFetchingRemoteBooks.accept(false) }
                    do {
                        let books = try await useCase.fetchRemoteBooks()
                        guard !Task.isCancelled else { return }
                        remoteBooks.accept(books)
                    } catch {
                        AppLogger.network.error("서버 단어장 목록 조회 실패: \(String(describing: error), privacy: .public)")
                        reportError(error)
                    }
                }
            }
            .disposed(by: disposeBag)

        return Output(bookItems: bookItems.asDriver(), alertMessage: alertMessage.asSignal())
    }
}
