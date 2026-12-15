import RxCocoa
import RxSwift
import SnapKit
import UIKit

protocol AddVocabViewControllerDelegate: AnyObject {
    func addVocabDidFinishEditing()
}

final class AddVocabViewController: BaseViewController {
    private let disposeBag = DisposeBag()
    private let viewModel: AddVocabViewModel
    weak var delegate: AddVocabViewControllerDelegate?

    init(viewModel: AddVocabViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    @MainActor
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - UI 프로퍼티

    private let wordTextField = UIKitRoundedTextField(placeholder: String(localized: "단어"))
    private let meaningTextField = UIKitRoundedTextField(placeholder: String(localized: "뜻"))
    private let partOfSpeechSegmentedControl = AddVocabViewController.makePartOfSpeechSegmentedControl()
    private lazy var saveButton = UIKitPrimaryFillButton(
        title: viewModel.isEditing ? String(localized: "수정") : String(localized: "저장")
    )

    override func viewDidLoad() {
        super.viewDidLoad()
        configHierarchy()
        configLayout()
        configView()

        bind()
    }

    override func configHierarchy() {
        [
            wordTextField,
            meaningTextField,
            partOfSpeechSegmentedControl,
            saveButton
        ].forEach { view.addSubview($0) }
    }

    override func configLayout() {
        wordTextField.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(AppSpacing.space24)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space20)
            make.height.equalTo(48)
        }

        meaningTextField.snp.makeConstraints { make in
            make.top.equalTo(wordTextField.snp.bottom).offset(AppSpacing.space16)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space20)
            make.height.equalTo(48)
        }

        partOfSpeechSegmentedControl.snp.makeConstraints { make in
            make.top.equalTo(meaningTextField.snp.bottom).offset(AppSpacing.space16)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space20)
            make.height.equalTo(40)
        }

        saveButton.snp.makeConstraints { make in
            make.top.equalTo(partOfSpeechSegmentedControl.snp.bottom).offset(AppSpacing.space32)
            make.horizontalEdges.equalToSuperview().inset(AppSpacing.space20)
            make.height.equalTo(48)
        }
    }

    override func configView() {
        view.backgroundColor = UIKitAppColor.background
        navigationItem.title = viewModel.isEditing ? "Edit a word" : "Add a word"
        wordTextField.accessibilityIdentifier = "addVocab.word"
        meaningTextField.accessibilityIdentifier = "addVocab.meaning"
        partOfSpeechSegmentedControl.accessibilityIdentifier = "addVocab.partOfSpeech"
        saveButton.accessibilityIdentifier = "addVocab.save"

        if let form = viewModel.initialForm {
            wordTextField.text = form.word
            meaningTextField.text = form.meaning
            partOfSpeechSegmentedControl.selectedSegmentIndex = form.partOfSpeechIndex
        }
    }
}

// MARK: - UI 팩토리

extension AddVocabViewController {
    private static func makePartOfSpeechSegmentedControl() -> UISegmentedControl {
        let control = UISegmentedControl(items: PartOfSpeech.allCases.map(\.title))
        control.selectedSegmentIndex = 0
        control.backgroundColor = UIKitAppColor.card
        control.selectedSegmentTintColor = UIKitAppColor.inverse
        control.layer.cornerRadius = AppRadius.radius20
        control.layer.borderWidth = AppBorder.thin
        control.layer.borderColor = UIKitAppColor.gray30.cgColor
        control.clipsToBounds = true
        control.setTitleTextAttributes(
            [.font: UIKitAppFont.label, .foregroundColor: UIKitAppColor.textPrimary],
            for: .normal
        )
        control.setTitleTextAttributes(
            [.font: UIKitAppFont.label, .foregroundColor: UIKitAppColor.onInverse],
            for: .selected
        )

        return control
    }
}

// MARK: - 바인딩

extension AddVocabViewController {
    private func bind() {
        let input = AddVocabViewModel.Input(
            wordTextField: wordTextField.rx.text.orEmpty.asObservable(),
            meaningTextField: meaningTextField.rx.text.orEmpty.asObservable(),
            partOfSpeechSegment: partOfSpeechSegmentedControl.rx.selectedSegmentIndex.asObservable(),
            savedButtonTapped: saveButton.rx.tap.asObservable()
        )
        let output = viewModel.transform(input: input)

        output.alertMessage
            .emit(with: self) { owner, message in
                AlertPresenter.showNotificationAlert(on: owner, title: String(localized: "알림"), message: message)
            }.disposed(by: disposeBag)

        output.isValidSave
            .drive(saveButton.rx.isEnabled)
            .disposed(by: disposeBag)

        output.resetTrigger
            .emit(with: self) { owner, _ in
                owner.wordTextField.text = ""
                owner.meaningTextField.text = ""
                owner.partOfSpeechSegmentedControl.selectedSegmentIndex = 0
                owner.showToast(String(localized: "단어가 추가 되었습니다."))
            }.disposed(by: disposeBag)

        output.editCompleted
            .emit(with: self) { owner, _ in
                owner.delegate?.addVocabDidFinishEditing()
            }.disposed(by: disposeBag)
    }
}
