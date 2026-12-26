import ComposableArchitecture
import Data
import Domain
import FirebaseCore
import FirebaseMessaging
import OSLog
import UIKit
import Util
import Vendor

class AppDelegate: UIResponder, UIApplicationDelegate {
    private(set) lazy var container = AppDIContainer()
    private(set) lazy var store = Store(initialState: AppFeature.State()) { AppFeature() }

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions _: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        FirebaseApp.configure()
        CrashReporter.connect(CrashlyticsSender())
        let installationID = DefaultInstallationIDRepository().installationID
        CrashReporter.setUserID(installationID)
        let processInfo = ProcessInfo.processInfo
        let amplitudeAPIKey = Bundle.main.object(forInfoDictionaryKey: "AmplitudeAPIKey") as? String ?? ""
        if !AnalyticsReporter.isTestRun(environment: processInfo.environment, arguments: processInfo.arguments),
           let sender = AmplitudeSender(apiKey: amplitudeAPIKey, userID: installationID) {
            AnalyticsReporter.connect(sender)
        }
        CrashReporter.shouldRecord = CrashReportPolicy.shouldRecord
        CrashReporter.setValue(Bundle.main.preferredLocalizations.first ?? "unknown", for: .appLanguage)
        DeviceContextMonitor.start()
        HangDiagnosticsReporter.shared.start()

        UNUserNotificationCenter.current().delegate = self
        
        let authOptions: UNAuthorizationOptions = [.alert, .badge, .sound]
        UNUserNotificationCenter.current().requestAuthorization(
            options: authOptions,
            completionHandler: { @Sendable _, _ in }
        )
        
        application.registerForRemoteNotifications()
        
        Messaging.messaging().delegate = self
        
        Messaging.messaging().token { @Sendable token, error in
            if let error {
                AppLogger.push.failure("FCM 토큰 조회 실패", error)
                CrashReporter.record(error)
            } else if token != nil {
                AppLogger.push.debug("FCM 토큰 조회 성공")
            }
        }

        prepareAppDependencies()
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
        container.makeApplySavedAppearanceModeUseCase().execute()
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
