@testable import Danogotchi
import Foundation
import RxCocoa
import RxSwift
import Testing

@MainActor
final class SearchThemeSavingTests {
    private let rawURL = "https://images.example.test/photo?ixid=test"

    @Test func noSelectionOrDeselectionPreventsSaving() async {
        let screen = Fixture()
        let started = TestExpectation(description: "save must not start without a selection")
        started.isInverted = true
        await screen.save.setOnStart { started.fulfill() }

        screen.submit.accept(())
        #expect(screen.submitHidden)

        screen.selection.accept(rawURL)
        #expect(!screen.submitHidden)
        screen.selection.accept(nil)
        screen.submit.accept(())
        #expect(screen.submitHidden)
        await fulfillment(of: [started], timeout: 0.1)
        let rawURLs = await screen.save.rawURLs
        #expect(rawURLs.isEmpty)
        #expect(screen.savingStates == [false])
        #expect(screen.savedCount == 0)
    }

    @Test func pendingSaveBlocksDuplicateSubmitsAndFinishesOnlyAfterSuccess() async {
        let screen = Fixture()
        screen.selection.accept(rawURL)
        await submitAndWaitForStart(screen)
        screen.submit.accept(())
        screen.submit.accept(())

        let rawURLs = await screen.save.rawURLs
        #expect(rawURLs == [rawURL])
        #expect(screen.savingStates == [false, true])
        #expect(screen.savedCount == 0)
        #expect(screen.alerts.isEmpty)

        await finish(screen, with: .success(()))
        #expect(screen.savingStates == [false, true, false])
        #expect(screen.savedCount == 1)
        #expect(screen.alerts.isEmpty)
    }

    @Test func failureClearsLoadingWithoutFinishingAndSameSelectionCanRetry() async {
        let screen = Fixture()
        screen.selection.accept(rawURL)
        await submitAndWaitForStart(screen)
        await finish(screen, with: .failure(CocoaError(.fileWriteOutOfSpace)))

        #expect(screen.savingStates == [false, true, false])
        #expect(screen.savedCount == 0)
        #expect(screen.alerts == ["잠시후 다시 시도해주세요"])
        #expect(screen.reporter.errors.count == 1, "저장 실패는 한 번 보고한다")
        #expect(screen.selection.value == rawURL)
        #expect(!screen.submitHidden)

        await submitAndWaitForStart(screen)
        let rawURLs = await screen.save.rawURLs
        #expect(rawURLs == [rawURL, rawURL])
        #expect(screen.savingStates.last == true)
        #expect(screen.savedCount == 0)
        await finish(screen, with: .success(()))
        #expect(screen.savingStates == [false, true, false, true, false])
        #expect(screen.savedCount == 1)
        #expect(screen.alerts.count == 1)
        #expect(screen.reporter.errors.count == 1)
    }

    @Test func closingScreenDuringSaveDoesNotReportLateFailure() async throws {
        let save = ControlledSaveThemeUseCase()
        let reported = TestExpectation(description: "a save cancelled by closing the screen must not be reported")
        reported.isInverted = true
        var viewModel: SearchThemeViewModel? = SearchThemeViewModel(
            searchThemeUseCase: UnusedSearchThemeUseCase(), saveThemeUseCase: save,
            reportError: { _ in reported.fulfill() }
        )
        let selection = BehaviorRelay<String?>(value: rawURL)
        let submit = PublishRelay<Void>()
        let output = try #require(viewModel).transform(input: .init(
            viewWillAppear: .never(), searchText: .never(), loadNextPage: .never(), textEndTrigger: .never(),
            selectedTheme: selection.asObservable(), submitTapped: submit.asObservable()
        ))
        let bag = DisposeBag()
        output.alertMessage.emit(onNext: { _ in reported.fulfill() }).disposed(by: bag)
        output.themeSaved.emit(onNext: { reported.fulfill() }).disposed(by: bag)
        let started = TestExpectation(description: "save started")
        await save.setOnStart { started.fulfill() }
        submit.accept(())
        await fulfillment(of: [started], timeout: 2)

        // 화면이 닫혀 ViewModel이 해제된 뒤 저장이 실패로 끝난다
        weak var released = viewModel
        viewModel = nil
        #expect(released == nil)
        await save.complete(.failure(URLError(.cancelled)))

        await fulfillment(of: [reported], timeout: 0.2)
    }

    // MARK: - Helpers

    /// 저장은 ViewModel의 Task 안에서 시작되므로 시작될 때까지 기다린다
    private func submitAndWaitForStart(_ screen: Fixture) async {
        let started = TestExpectation(description: "save started")
        await screen.save.setOnStart { started.fulfill() }
        screen.submit.accept(())
        await fulfillment(of: [started], timeout: 2)
    }

    /// 저장을 끝내고 로딩 표시가 꺼질 때까지 기다린다
    private func finish(_ screen: Fixture, with result: Result<Void, Error>) async {
        let finished = TestExpectation(description: "save finished")
        screen.onSavingState = { if !$0 { finished.fulfill() } }
        await screen.save.complete(result)
        await fulfillment(of: [finished], timeout: 2)
        screen.onSavingState = nil
    }

    @MainActor
    private final class Fixture {
        let selection = BehaviorRelay<String?>(value: nil)
        let submit = PublishRelay<Void>()
        let save = ControlledSaveThemeUseCase()
        let reporter = ErrorRecorder()
        let viewModel: SearchThemeViewModel
        private let disposeBag = DisposeBag()
        var savingStates: [Bool] = []
        var savedCount = 0
        var alerts: [String] = []
        var submitHidden = true
        var onSavingState: ((Bool) -> Void)?

        init() {
            viewModel = SearchThemeViewModel(
                searchThemeUseCase: UnusedSearchThemeUseCase(),
                saveThemeUseCase: save,
                reportError: { [reporter] in reporter.record($0) }
            )
            let output = viewModel.transform(input: .init(
                viewWillAppear: .never(), searchText: .never(), loadNextPage: .never(), textEndTrigger: .never(),
                selectedTheme: selection.asObservable(), submitTapped: submit.asObservable()
            ))
            output.isSaving.drive(onNext: { [weak self] in
                self?.savingStates.append($0)
                self?.onSavingState?($0)
            }).disposed(by: disposeBag)
            output.themeSaved.emit(onNext: { [weak self] in self?.savedCount += 1 }).disposed(by: disposeBag)
            output.alertMessage.emit(onNext: { [weak self] in self?.alerts.append($0) }).disposed(by: disposeBag)
            output.buttonEnable.drive(onNext: { [weak self] in self?.submitHidden = $0 }).disposed(by: disposeBag)
        }
    }
}

/// 저장 완료 시점을 테스트가 직접 정하도록 continuation을 붙잡아 둔다
private actor ControlledSaveThemeUseCase: SaveThemeUseCase {
    private(set) var rawURLs: [String] = []
    private var pending: CheckedContinuation<Void, Error>?
    private var onStart: (@Sendable () -> Void)?

    func setOnStart(_ handler: @escaping @Sendable () -> Void) {
        onStart = handler
    }

    func execute(rawUrl: String) async throws {
        rawURLs.append(rawUrl)
        #expect(pending == nil, "A pending save must not be replaced by another submit")
        try await withCheckedThrowingContinuation { continuation in
            pending = continuation
            onStart?()
            onStart = nil
        }
    }

    func complete(_ result: Result<Void, Error>) {
        guard let pending else {
            Issue.record("No pending save")
            return
        }
        self.pending = nil
        pending.resume(with: result)
    }
}

private struct UnusedSearchThemeUseCase: SearchThemeUseCase {
    func execute(query _: String, page _: Int) async throws -> SearchPhotoEntity {
        Issue.record("Saving a selected theme must not start a search")
        throw URLError(.unsupportedURL)
    }
}

/// viewModel이 let이라 init 안에서 self를 캡처할 수 없어 별도 객체에 기록한다
private final class ErrorRecorder {
    private(set) var errors: [Error] = []
    func record(_ error: Error) { errors.append(error) }
}
