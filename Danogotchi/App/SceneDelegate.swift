import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var appCoordinator: AppFlowCoordinator?
    #if DEBUG
    private var studyStatsTestCoordinator: MainCoordinator?
    #endif
    
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = (scene as? UIWindowScene) else { return }
        #if DEBUG
        UITestingSupport.resetIfRequested()
        UITestingSupport.stubImageHostIfRequested()
        #endif
        let window = UIWindow(windowScene: scene)
        let container = AppDIContainer(screenPixelSize: scene.screen.nativeBounds.size, window: window)
        self.window = window
        #if DEBUG
        UITestingSupport.seedMainFlowIfRequested(container: container)
        UITestingSupport.seedPetStateIfRequested(container: container)
        UITestingSupport.seedThemeSelectedIfRequested(container: container)
        UITestingSupport.seedSolidThemeIfRequested(container: container)
        if let coordinator = UITestingSupport.startStudyStatsIfRequested(window: window, container: container) {
            studyStatsTestCoordinator = coordinator
            return
        }
        #endif
        appCoordinator = AppFlowCoordinator(window: window, container: container)
        appCoordinator?.start()
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        CrashReporter.log("scene: active")
    }

    func sceneWillResignActive(_ scene: UIScene) {
        
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        CrashReporter.log("scene: foreground")
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        CrashReporter.log("scene: background")
    }
}
