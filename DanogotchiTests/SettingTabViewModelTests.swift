@testable import Danogotchi
import Foundation
import RxCocoa
import RxSwift
import Testing

@MainActor
final class SettingTabViewModelTests {
    @Test func sectionsFollowCategoryOrderAndVersionComesFromEnvironment() {
        let screen = SettingTestScreen()
        #expect(screen.sections.map(\.category) == SettingMenu.Category.allCases)
        #expect(screen.sections.map { $0.items.map(\.action) } ==
            SettingMenu.Category.allCases.map { $0.list.map(\.action) })
        #expect(screen.appVersion == "v 1.2.3")
    }

    @Test func reminderStateStartsFromUseCaseAndFollowsSuccessfulToggle() {
        let screen = SettingTestScreen(reminderEnabled: false)
        #expect(screen.isReminderOn == false)

        screen.toggle.accept(true)
        #expect(screen.isReminderOn == true)
        #expect(screen.reminder.setCalls == [true])
        #expect(screen.alerts.isEmpty)

        screen.toggle.accept(false)
        #expect(screen.isReminderOn == false)
    }

    @Test func failedToggleAlertsAndRevertsToStoredValue() {
        let screen = SettingTestScreen(reminderEnabled: true)
        screen.reminder.failsSetEnabled = true

        screen.toggle.accept(false)

        #expect(screen.alerts == [String(localized: "알림 설정을 변경하지 못했어요. 다시 시도해주세요.")])
        // 스위치는 실제 저장값으로 되돌아간다
        #expect(screen.isReminderOn == true)
    }

    @Test func appearanceModeStartsFromUseCaseAndPersistsSelection() {
        let screen = SettingTestScreen(appearanceMode: .light)
        #expect(screen.appearanceMode == .light)

        screen.selectAppearance.accept(.dark)
        #expect(screen.appearanceMode == .dark)
        #expect(screen.appearance.setCalls == [.dark])

        screen.selectAppearance.accept(.system)
        #expect(screen.appearanceMode == .system)
        #expect(screen.appearance.current == .system)
    }

    @Test func selectingMenuEmitsActionAndOnlyInquiryBuildsMailBody() throws {
        let screen = SettingTestScreen()
        let inquiry = try #require(SettingMenu.Category.support.list.first { $0.action == .inquiry })
        let theme = try #require(SettingMenu.Category.general.list.first { $0.action == .searchTheme })

        screen.select.accept(theme)
        screen.select.accept(inquiry)

        #expect(screen.actions == [.searchTheme, .inquiry])
        #expect(screen.mailBodies.count == 1)
        let body = screen.mailBodies[0]
        #expect(body.contains("v 1.2.3"))
        #expect(body.contains("iPhone"))
        #expect(body.contains("26.0"))
        #expect(body.contains("TEST-INSTALL-ID"), "문의 ID로 Crashlytics 콘솔에서 찾을 수 있어야 한다")
    }
}

private struct TestAppEnvProvider: AppEnvProvider {
    let appVersion = "1.2.3"
    let appVersionDisplay = "v 1.2.3"
    let deviceModel = "iPhone"
    let systemVersion = "26.0"
    let installationID = "TEST-INSTALL-ID"
}

private final class ControlledReminderUseCase: StudyReminderUseCase {
    var isEnabled: Bool
    var failsSetEnabled = false
    private(set) var setCalls: [Bool] = []

    init(isEnabled: Bool) { self.isEnabled = isEnabled }

    func setEnabled(_ isEnabled: Bool) throws {
        setCalls.append(isEnabled)
        if failsSetEnabled { throw CocoaError(.fileWriteOutOfSpace) }
        self.isEnabled = isEnabled
    }

    func refresh() throws {}
}

private final class ControlledAppearanceModeUseCase: AppearanceModeUseCase {
    private(set) var current: AppearanceMode
    private(set) var setCalls: [AppearanceMode] = []

    init(current: AppearanceMode) { self.current = current }

    func set(_ mode: AppearanceMode) {
        setCalls.append(mode)
        current = mode
    }

    func applySaved() {}
}

@MainActor
private final class SettingTestScreen {
    let reminder: ControlledReminderUseCase
    let appearance: ControlledAppearanceModeUseCase
    let select = PublishRelay<SettingMenu>()
    let toggle = PublishRelay<Bool>()
    let selectAppearance = PublishRelay<AppearanceMode>()
    private(set) var sections: [SettingTabViewModel.SettingSection] = []
    private(set) var appVersion = ""
    private(set) var isReminderOn: Bool?
    private(set) var appearanceMode: AppearanceMode?
    private(set) var actions: [SettingMenu.Action] = []
    private(set) var mailBodies: [String] = []
    private(set) var alerts: [String] = []
    private let viewModel: SettingTabViewModel
    private let bag = DisposeBag()

    init(reminderEnabled: Bool = true, appearanceMode: AppearanceMode = .system) {
        reminder = ControlledReminderUseCase(isEnabled: reminderEnabled)
        appearance = ControlledAppearanceModeUseCase(current: appearanceMode)
        viewModel = SettingTabViewModel(
            appEnv: TestAppEnvProvider(),
            studyReminderUseCase: reminder,
            appearanceModeUseCase: appearance
        )
        let output = viewModel.transform(input: .init(
            itemSelected: select.asObservable(),
            reminderToggled: toggle.asObservable(),
            appearanceSelected: selectAppearance.asObservable()
        ))
        output.sections.drive(onNext: { [weak self] in self?.sections = $0 }).disposed(by: bag)
        output.appVersion.drive(onNext: { [weak self] in self?.appVersion = $0 }).disposed(by: bag)
        output.isReminderOn.drive(onNext: { [weak self] in self?.isReminderOn = $0 }).disposed(by: bag)
        output.appearanceMode.drive(onNext: { [weak self] in self?.appearanceMode = $0 }).disposed(by: bag)
        output.action.emit(onNext: { [weak self] in self?.actions.append($0) }).disposed(by: bag)
        output.mailBody.emit(onNext: { [weak self] in self?.mailBodies.append($0) }).disposed(by: bag)
        output.alertMessage.emit(onNext: { [weak self] in self?.alerts.append($0) }).disposed(by: bag)
    }
}
