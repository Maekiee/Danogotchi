import ComposableArchitecture
import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var appCoordinator: AppFlowCoordinator?
    #if DEBUG
        private var studyStatsTestCoordinator: MainCoordinator?
    #endif
    // shortcut: 씬이 다시 연결돼도 클라이언트는 첫 컨테이너의 것을 계속 씀, 3-3에서 컨테이너를 앱에서 한 번만 만들 때 정리
    private static var didInstallClients = false
    
    func scene(_ scene: UIScene, willConnectTo _: UISceneSession, options _: UIScene.ConnectionOptions) {
        guard let scene = (scene as? UIWindowScene) else { return }
        #if DEBUG
            UITestingSupport.resetIfRequested()
            UITestingSupport.stubImageHostIfRequested()
        #endif
        let window = UIWindow(windowScene: scene)
        let container = AppDIContainer(screenPixelSize: scene.screen.nativeBounds.size, window: window)
        self.window = window
        if !Self.didInstallClients {
            Self.didInstallClients = true
            prepareDependencies {
                container.installLiveClients(into: &$0)
                #if DEBUG
                    UITestingSupport.installClientsIfRequested(into: &$0)
                #endif
            }
        }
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

    func sceneDidDisconnect(_: UIScene) {}

    func sceneDidBecomeActive(_: UIScene) {
        CrashReporter.log("scene: active")
    }

    func sceneWillResignActive(_: UIScene) {}

    func sceneWillEnterForeground(_: UIScene) {
        CrashReporter.log("scene: foreground")
    }

    func sceneDidEnterBackground(_: UIScene) {
        CrashReporter.log("scene: background")
    }
}
