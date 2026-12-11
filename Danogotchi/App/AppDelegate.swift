import FirebaseCore
import FirebaseMessaging
import IQKeyboardManagerSwift
import OSLog
import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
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

        IQKeyboardManager.shared.isEnabled = true
        
        UNUserNotificationCenter.current().delegate = self
        
        let authOptions: UNAuthorizationOptions = [.alert, .badge, .sound]
        UNUserNotificationCenter.current().requestAuthorization(
            options: authOptions,
            completionHandler: { _, _ in }
        )
        
        application.registerForRemoteNotifications()
        
        Messaging.messaging().delegate = self
        
        Messaging.messaging().token { token, error in
            if let error {
                AppLogger.push.error("FCM 토큰 조회 실패: \(String(describing: error), privacy: .public)")
                CrashReporter.record(error)
            } else if token != nil {
                AppLogger.push.debug("FCM 토큰 조회 성공")
            }
        }
        
        return true
    }
    
    // MARK: UISceneSession Lifecycle
    
    func application(
        _: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options _: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }
    
    func application(_: UIApplication, didDiscardSceneSessions _: Set<UISceneSession>) {}
}

extension AppDelegate: UNUserNotificationCenterDelegate {}

extension AppDelegate: MessagingDelegate {
    /// 디바이스 토큰 변경 수신
    func messaging(_: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        AppLogger.push.debug("FCM 등록 토큰 갱신 (수신: \(fcmToken != nil, privacy: .public))")
        
        let dataDict: [String: String] = ["token": fcmToken ?? ""]
        NotificationCenter.default.post(
            name: Notification.Name("FCMToken"),
            object: nil,
            userInfo: dataDict
        )
    }
}
