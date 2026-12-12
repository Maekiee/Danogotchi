@testable import Danogotchi
import Foundation
import RxCocoa
import RxSwift
import Testing

private final class RecordingExperienceUseCase: EarnExperienceUseCase {
    var failsRecord = false
    var failsCommit = false
    /// 켜면 저장 실패 대신 복구 불가능한 대상 부재를 던진다.
    var failsAsMissingEntity = false
    private var failure: Error { failsAsMissingEntity ? PersistenceError.entityNotFound : CocoaError(.fileWriteOutOfSpace) }
    var records: [(UUID, Bool)] = []
    var attempts: [QuizAnswer] = []
    var commits: [(Int, Int, Int)] = []

    func record(_ answer: QuizAnswer) throws -> Int {
        attempts.append(answer)
        let isCorrect = answer.history.isCorrect
        records.append((answer.history.vocabId, isCorrect))
        if failsRecord { throw failure }
        return isCorrect ? 20 : 0
    }

    func commit(earned: Int, correct: Int, total: Int) throws -> ExperienceGain {
        commits.append((earned, correct, total))
        if failsCommit { throw failure }
        return ExperienceGain(earned: earned, perfectBonus: ExperienceGain.perfectBonus(correct: correct, total: total))
    }
}

private final class RecordingReminderUseCase: StudyReminderUseCase {
    var isEnabled = true
    var refreshCount = 0
    var failsRefresh = false
    func setEnabled(_ enabled: Bool) throws { isEnabled = enabled }
    func refresh() throws {
        refreshCount += 1
        if failsRefresh { throw CocoaError(.fileReadUnknown) }
    }
}

private final class ErrorRecorder {
    private(set) var errors: [Error] = []
    func record(_ error: Error) { errors.append(error) }
}

@MainActor
private final class QuizTestScreen {
    let experience = RecordingExperienceUseCase()
    let reminder = RecordingReminderUseCase()
    let reporter = ErrorRecorder()
    let selected = PublishRelay<Int>()
    let retry = PublishRelay<Void>()
    let viewModel: QuizViewModel
    private let bag = DisposeBag()
    var choices: [String] = []
    var question = ""
    var answers: [QuizViewModel.AnswerResult] = []
    var completions: [QuizResult] = []
    var failures = 0
    var lastFailure: QuizViewModel.SaveFailure?
    var canAnswer = false

    init(questionCount: Int = 1) {
        let words = makeQuizWords(4)
        viewModel = QuizViewModel(earnExperienceUseCase: experience, studyReminderUseCase: reminder,
                                  quizData: QuizData(words: Array(words.prefix(questionCount)), allWord: words),
                                  reportError: { [reporter] in reporter.record($0) })
        let output = viewModel.transform(input: .init(choiceSelected: selected.asObservable(), retrySave: retry.asObservable()))
        output.choices.drive(onNext: { [weak self] in self?.choices = $0 }).disposed(by: bag)
        output.questionWord.drive(onNext: { [weak self] in self?.question = $0 }).disposed(by: bag)
        output.answerResult.emit(onNext: { [weak self] in self?.answers.append($0) }).disposed(by: bag)
        output.quizCompleted.emit(onNext: { [weak self] in self?.completions.append($0.result) }).disposed(by: bag)
        output.saveFailed.emit(onNext: { [weak self] in
            self?.failures += 1
            self?.lastFailure = $0
        }).disposed(by: bag)
        output.canAnswer.drive(onNext: { [weak self] in self?.canAnswer = $0 }).disposed(by: bag)
    }

    func answer(correct: Bool = true) throws {
        let meaning = question.replacingOccurrences(of: "word", with: "meaning")
        let index = try #require(choices.firstIndex(where: { correct ? $0 == meaning : $0 != meaning }))
        selected.accept(index)
    }
}

@MainActor
final class QuizViewModelTests {
    @Test func newQuizInstanceStartsNewSessionAndUnansweredQuizStoresNothing() throws {
        let first = QuizTestScreen()
        #expect(first.experience.attempts.isEmpty)
        try first.answer()
        let next = QuizTestScreen()
        try next.answer()
        #expect(first.experience.attempts.first?.session.id != next.experience.attempts.first?.session.id)
        #expect(first.experience.attempts.first?.history.questionIndex == 0)
        #expect(next.experience.attempts.first?.history.questionIndex == 0)
    }

    @Test func answerFailureRetainsSelectionAndRetryRecordsOnce() throws {
        let screen = QuizTestScreen()
        screen.experience.failsRecord = true
        try screen.answer()
        screen.viewModel.moveToNextQuestion()
        #expect(screen.failures == 1)
        #expect(screen.answers.isEmpty)
        #expect(!screen.canAnswer)
        #expect(screen.experience.commits.isEmpty)
        let firstAttempt = try #require(screen.experience.records.first)
        try screen.answer(correct: false) // 저장 실패 중 다른 답을 받지 않는다.
        #expect(screen.experience.records.count == 1)

        screen.experience.failsRecord = false
        screen.retry.accept(())
        screen.retry.accept(())
        #expect(screen.experience.records.count == 2)
        #expect(screen.experience.records.last?.0 == firstAttempt.0)
        #expect(screen.experience.records.last?.1 == firstAttempt.1)
        #expect(screen.answers.count == 1)
        #expect(screen.experience.attempts.first == screen.experience.attempts.last)
        screen.viewModel.moveToNextQuestion()
        #expect(screen.completions.first?.correct == 1)
        #expect(screen.completions.first?.experience.earned == 20)
    }

    @Test func commitRetryDoesNotRecordAnswersOrCompleteTwice() throws {
        let screen = QuizTestScreen()
        try screen.answer()
        screen.experience.failsCommit = true
        screen.viewModel.moveToNextQuestion()
        screen.viewModel.moveToNextQuestion()
        #expect(screen.failures == 1)
        #expect(screen.completions.isEmpty)
        #expect(screen.experience.commits.count == 1)
        #expect(screen.reminder.refreshCount == 0)

        screen.experience.failsCommit = false
        screen.retry.accept(())
        screen.retry.accept(())
        screen.viewModel.moveToNextQuestion()
        #expect(screen.experience.records.count == 1)
        #expect(screen.experience.commits.count == 2)
        #expect(screen.experience.commits.last?.0 == 20)
        #expect(screen.completions.count == 1)
        #expect(screen.reminder.refreshCount == 1)
    }

    @Test func missingWordReportsUnrecoverableSoRetryIsNotOffered() throws {
        let screen = QuizTestScreen()
        screen.experience.failsRecord = true
        screen.experience.failsAsMissingEntity = true
        try screen.answer()
        #expect(screen.failures == 1)
        #expect(screen.lastFailure == .unrecoverable)

        // 같은 조회를 반복할 뿐이므로 재시도해도 복구 불가 신호가 이어진다.
        screen.retry.accept(())
        #expect(screen.failures == 2)
        #expect(screen.lastFailure == .unrecoverable)
        #expect(screen.answers.isEmpty)
        #expect(!screen.canAnswer)
    }

    @Test func endingFailedSessionIgnoresPendingRetryAndNextQuestion() throws {
        let screen = QuizTestScreen()
        screen.experience.failsRecord = true
        try screen.answer()
        screen.viewModel.endSession()
        screen.experience.failsRecord = false
        screen.retry.accept(())
        screen.viewModel.moveToNextQuestion()
        try screen.answer()
        #expect(screen.experience.records.count == 1)
        #expect(screen.experience.commits.isEmpty)
        #expect(screen.completions.isEmpty)
    }

    @Test func distinctChoicesGradeAnswersAndAccumulateSessionResult() throws {
        let screen = QuizTestScreen(questionCount: 2)
        #expect(Set(screen.choices).count == 4)
        try screen.answer()
        #expect(screen.answers.first?.isCorrect == true)
        screen.viewModel.moveToNextQuestion()
        #expect(screen.canAnswer)
        try screen.answer(correct: false)
        #expect(screen.answers.last?.isCorrect == false)
        screen.viewModel.moveToNextQuestion()
        let result = try #require(screen.completions.first)
        #expect(result.correct == 1)
        #expect(result.total == 2)
        #expect(result.incorrectWords.map(\.word) == ["word1"])
        #expect(result.experience.earned == 20)
        #expect(result.experience.perfectBonus == 0)
        #expect(screen.experience.attempts.map(\.history.questionIndex) == [0, 1])
        #expect(Set(screen.experience.attempts.map(\.session.id)).count == 1)
    }

    @Test func reminderFailureDoesNotRetryAlreadySavedExperience() throws {
        let screen = QuizTestScreen()
        screen.reminder.failsRefresh = true
        try screen.answer()
        screen.viewModel.moveToNextQuestion()
        screen.retry.accept(())
        #expect(screen.experience.commits.count == 1)
        #expect(screen.completions.count == 1)
        #expect(screen.failures == 0)
        #expect(screen.reporter.errors.count == 1, "알림 갱신 실패는 화면을 막지 않고 한 번 보고한다")
    }
}
