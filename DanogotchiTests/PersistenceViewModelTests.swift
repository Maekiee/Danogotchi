import CoreData
@testable import Danogotchi
import RxCocoa
import RxSwift
import Testing

@MainActor
final class PersistenceViewModelTests {
    @Test func failedOnboardingActivationStaysAndNextTapRetries() async throws {
        let context = makeFailingSaveContext()
        let books = DefaultVocabBookRepository(context: context)
        // 이미 받은 기존 설치본 — 저장 실패만 본다
        _ = try books.createBook(title: "travel", bookType: .travel, level: .a1)
        let remote = ControlledRemoteVocabBookRepository()
        let vm = OnboardingInterestViewModel(selectInterestUseCase: DefaultSelectInterestUseCase(
            setActiveBookUseCase: DefaultSetActiveBookUseCase(
                vocabBookRepository: books,
                remoteVocabBookRepository: remote,
                analytics: NoopAnalyticsTracker()
            ),
            vocabBookRepository: books,
            analytics: NoopAnalyticsTracker()
        ))
        let next = PublishRelay<Void>()
        let output = vm.transform(input: .init(topicSelected: .just(.travel), nextTapped: next.asObservable()))
        let bag = DisposeBag()
        var finished = 0
        var failures = 0
        output.didFinish.emit(onNext: { finished += 1 }).disposed(by: bag)
        output.alertMessage.emit(onNext: { _ in failures += 1 }).disposed(by: bag)
        context.failsSave = true
        next.accept(())
        await waitUntil { failures == 1 }
        #expect(finished == 0)
        context.failsSave = false
        next.accept(())
        await waitUntil { finished == 1 }
        #expect(failures == 1)
        #expect(try (books.readActiveBooks().map(\.key)) == [travelA1])
        #expect(remote.fetchedKeys.isEmpty)
    }
}
