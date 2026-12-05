import UIKit
import OSLog
import FirebaseCore
import FirebaseMessaging
import IQKeyboardManagerSwift

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        
        FirebaseApp.configure()
        CrashReporter.setUserID(DefaultInstallationIDRepository().installationID)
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
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }
    
    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
    }
    
}

extension AppDelegate: UNUserNotificationCenterDelegate {
}

extension AppDelegate: MessagingDelegate {
    
    // 디바이스 토큰 변경 수신
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        AppLogger.push.debug("FCM 등록 토큰 갱신 (수신: \(fcmToken != nil, privacy: .public))")
        
        let dataDict: [String: String] = ["token": fcmToken ?? ""]
        NotificationCenter.default.post(
            name: Notification.Name("FCMToken"),
            object: nil,
            userInfo: dataDict
        )
    }
}
