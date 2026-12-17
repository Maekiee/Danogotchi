import ComposableArchitecture
import FirebaseCore
import FirebaseMessaging
import OSLog
import UIKit

class AppDelegate: UIResponder, UIApplicationDelegate {
    /// UI 테스트 초기화 뒤에 만들어야 해서 didFinishLaunching에서 처음 읽는다
    private(set) lazy var container = AppDIContainer(screenPixelSize: UIScreen.main.nativeBounds.size)
    /// 클라이언트를 넣은 뒤, 루트 화면이 처음 읽을 때 만든다
    private(set) lazy var store = Store(initialState: AppFeature.State()) { AppFeature() }
    private var sceneObservers: [NSObjectProtocol] = []

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions _: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        FirebaseApp.configure()
        let installationID = DefaultInstallationIDRepository().installationID
        CrashReporter.setUserID(installationID)
        let processInfo = ProcessInfo.processInfo
        if !AnalyticsReporter.isTestRun(environment: processInfo.environment, arguments: processInfo.arguments) {
            AnalyticsReporter.configure(apiKey: APIConfig.Amplitude.apiKey, userID: installationID)
        }
        CrashReporter.shouldRecord = CrashReportPolicy.shouldRecord
        CrashReporter.setValue(Bundle.main.preferredLocalizations.first ?? "unknown", for: .appLanguage)
        DeviceContextMonitor.start()
        HangDiagnosticsReporter.shared.start()

        UNUserNotificationCenter.current().delegate = self
        
        let authOptions: UNAuthorizationOptions = [.alert, .badge, .sound]
        UNUserNotificationCenter.current().requestAuthorization(
            options: authOptions,
            // 시스템이 메인 밖에서 부르므로 @Sendable이 없으면 실행 중 격리 검사에 걸림
            completionHandler: { @Sendable _, _ in }
        )
        
        application.registerForRemoteNotifications()
        
        Messaging.messaging().delegate = self
        
        Messaging.messaging().token { @Sendable token, error in
            if let error {
                AppLogger.push.error("FCM 토큰 조회 실패: \(String(describing: error), privacy: .public)")
                CrashReporter.record(error)
            } else if token != nil {
                AppLogger.push.debug("FCM 토큰 조회 성공")
            }
        }

        prepareAppDependencies()
        logSceneLifecycle()
        return true
    }

    /// 컨테이너를 만들고 클라이언트 live 값을 프로세스에 한 번 넣는다
    private func prepareAppDependencies() {
        #if DEBUG
            UITestingSupport.resetIfRequested()
            UITestingSupport.stubImageHostIfRequested()
        #endif
        let container = container
        prepareDependencies {
            container.installLiveClients(into: &$0)
            #if DEBUG
                UITestingSupport.installClientsIfRequested(into: &$0)
            #endif
        }
        #if DEBUG
            UITestingSupport.seedMainFlowIfRequested(container: container)
            UITestingSupport.seedPetStateIfRequested(container: container)
            UITestingSupport.seedThemeSelectedIfRequested(container: container)
            UITestingSupport.seedSolidThemeIfRequested(container: container)
        #endif
        // 창이 보이기 전에 정해 두면 첫 그리기부터 저장한 모드다
        container.makeAppearanceModeUseCase().applySaved()
    }

    /// 크래시 리포트에 남기는 씬 상태 기록
    private func logSceneLifecycle() {
        let events = [
            (UIScene.didActivateNotification, "scene: active"),
            (UIScene.willEnterForegroundNotification, "scene: foreground"),
            (UIScene.didEnterBackgroundNotification, "scene: background")
        ]
        sceneObservers = events.map { name, message in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                CrashReporter.log(message)
            }
        }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {}

extension AppDelegate: MessagingDelegate {
    /// 디바이스 토큰 변경 수신
    nonisolated func messaging(_: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        AppLogger.push.debug("FCM 등록 토큰 갱신 (수신: \(fcmToken != nil, privacy: .public))")
        
        let dataDict: [String: String] = ["token": fcmToken ?? ""]
        NotificationCenter.default.post(
            name: Notification.Name("FCMToken"),
            object: nil,
            userInfo: dataDict
        )
    }
}
