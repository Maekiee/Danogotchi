import RxCocoa
import RxSwift
import SnapKit
import UIKit

protocol QuizViewControllerDelegate: AnyObject {
    func quizDidComplete(originalData: QuizData, result: QuizResult)
    func quizDidTapClose()
    func quizDidAbortAfterSaveFailure()
}

final class QuizViewController: BaseViewController {
    private let disposeBag = DisposeBag()
    private let viewModel: QuizViewModel
    weak var delegate: QuizViewControllerDelegate?
    
    init(viewModel: QuizViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - UI 프로퍼티

    private let closeButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "xmark"), for: .normal)
        button.tintColor = UIKitAppColor.textPrimary
        button.accessibilityIdentifier = "quiz.close"
        return button
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = String(localized: "단어 학습")
        label.textColor = UIKitAppColor.textPrimary
        label.font = UIKitAppFont.font(.bold, size: 17)
        label.textAlignment = .center
        label.accessibilityIdentifier = "quiz.progressTitle"
        return label
    }()

    private let currentQuestionLabel: UILabel = {
        let label = UILabel()
        label.textColor = UIKitAppColor.textPrimary
        label.font = UIKitAppFont.label
        return label
    }()

    private let progressView = UIKitCustomProgressView()
    private let totalQuestionLabel: UILabel = {
        let label = UILabel()
        label.textColor = UIKitAppColor.textPrimary
        label.font = UIKitAppFont.label
        return label
    }()

    private let quizQuestionCard = QuisQuestionCard()
    private let choiceButtons = (0..<4).map { index in
        let button = ChoiceButton()
        button.accessibilityIdentifier = "quiz.choice.\(index)"
        return button
    }

    private lazy var choiceStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = AppSpacing.space12
        stack.distribution = .fillEqually

        choiceButtons.forEach { stack.addArrangedSubview($0) }
        return stack
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        configHierarchy()
        configLayout()
        configView()
        
        bind()
    }
    
    override func configHierarchy() {
        [
            titleLabel,
            closeButton,
            progressView,
            quizQuestionCard,
            choiceStackView
        ].forEach { view.addSubview($0) }
    }
    
    override func configLayout() {
        titleLabel.snp.makeConstraints { make in
            make.centerY.equalTo(closeButton)
            make.centerX.equalToSuperview()
        }
        
        closeButton.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide)
            make.leading.equalTo(view.safeAreaLayoutGuide).offset(AppSpacing.space12)
            make.size.equalTo(44)
        }
        
        progressView.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(AppSpacing.space16)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space24)
            make.height.equalTo(12)
        }
        
        quizQuestionCard.snp.makeConstraints { make in
            make.top.equalTo(progressView.snp.bottom).offset(AppSpacing.space16)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space20)
            make.height.equalTo(160)
        }
        
        choiceStackView.snp.makeConstraints { make in
            make.top.equalTo(quizQuestionCard.snp.bottom).offset(48)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space24)
            make.bottom.lessThanOrEqualTo(view.safeAreaLayoutGuide).offset(-AppSpacing.space24)
        }
        
        for button in choiceButtons {
            button.snp.makeConstraints { make in
                make.height.equalTo(48)
            }
        }
    }
    
    override func configView() {
        view.backgroundColor = UIKitAppColor.background
    }
}

extension QuizViewController {
    /// 저장 실패 알림 표시, 이전 알림이 있으면 닫힌 뒤 표시
    private func presentSaveFailureAlert(
        _ failure: QuizViewModel.SaveFailure,
        onRetry: @escaping () -> Void
    ) {
        let alert = UIAlertController(
            title: String(localized: "저장 실패"),
            message: failure == .retryable
                ? String(localized: "학습 결과를 저장하지 못했어요. 다시 시도해주세요.")
                : String(localized: "학습 정보를 확인할 수 없어 결과를 저장할 수 없어요. 학습을 종료합니다."),
            preferredStyle: .alert
        )
        if failure == .retryable {
            alert.addAction(UIAlertAction(title: String(localized: "재시도"), style: .default) { _ in onRetry() })
        }
        alert.addAction(UIAlertAction(title: String(localized: "종료"), style: .cancel) { [weak self] _ in
            self?.viewModel.endSession()
            self?.delegate?.quizDidAbortAfterSaveFailure()
        })

        if let presented = presentedViewController {
            presented.dismiss(animated: true) { [weak self] in self?.present(alert, animated: true) }
        } else {
            present(alert, animated: true)
        }
    }

    private func bind() {
        let choiceTaps = Observable.merge(
            choiceButtons.enumerated().map { index, button in
                button.rx.tap.map { index }
            }
        )
        
        let retrySave = PublishRelay<Void>()
        let input = QuizViewModel.Input(
            choiceSelected: choiceTaps,
            retrySave: retrySave.asObservable()
        )
        
        let output = viewModel.transform(input: input)

        output.canAnswer
            .drive(with: self) { owner, enabled in
                owner.choiceButtons.forEach { $0.isEnabled = enabled }
            }.disposed(by: disposeBag)

        output.saveFailed
            .emit(with: self) { owner, failure in
                owner.presentSaveFailureAlert(failure) { retrySave.accept(()) }
            }.disposed(by: disposeBag)
        
        output.progress
            .drive(progressView.rx.progress)
            .disposed(by: disposeBag)
        
        Driver.combineLatest(output.currentQuestion, output.totalQuestion)
            .map { "\($0) / \($1)" }
            .drive(titleLabel.rx.text)
            .disposed(by: disposeBag)
        
        output.questionWord
            .drive(with: self) { owner, text in
                owner.quizQuestionCard.text = text
                owner.quizQuestionCard.cardBackgroundColor = UIKitAppColor.pastel(for: text)
            }.disposed(by: disposeBag)

        output.choices
            .drive(with: self) { owner, choices in
                for choiceButton in owner.choiceButtons {
                    choiceButton.apply(.idle)
                }

                for (button, title) in zip(owner.choiceButtons, choices) {
                    button.setTitle(title, for: .normal)
                }
            }.disposed(by: disposeBag)

        output.answerResult
            .emit(with: self) { owner, result in
                owner.choiceButtons.forEach { $0.isEnabled = false }

                owner.choiceButtons[result.selectedIndex]
                    .apply(result.isCorrect ? .correct : .wrong)

                if !result.isCorrect {
                    owner.choiceButtons[result.correctIndex].apply(.correct)
                }

                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak owner] in
                    owner?.viewModel.moveToNextQuestion()
                }
            }
            .disposed(by: disposeBag)
        
        output.quizCompleted
            .emit(with: self) { owner, completed in
                owner.delegate?.quizDidComplete(
                    originalData: completed.originalData,
                    result: completed.result
                )
            }.disposed(by: disposeBag)
        
        closeButton.rx.tap
            .bind(with: self) { owner, _ in
                owner.delegate?.quizDidTapClose()
            }.disposed(by: disposeBag)
    }
}
