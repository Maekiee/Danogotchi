import ComposableArchitecture
import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var appCoordinator: AppFlowCoordinator?
    #if DEBUG
        private var studyStatsTestCoordinator: MainCoordinator?
    #endif
    /// 클라이언트를 프로세스에 한 번 넣으므로 컨테이너도 씬이 다시 연결될 때 다시 쓴다
    private static var container: AppDIContainer?
    
    func scene(_ scene: UIScene, willConnectTo _: UISceneSession, options _: UIScene.ConnectionOptions) {
        guard let scene = (scene as? UIWindowScene) else { return }
        #if DEBUG
            UITestingSupport.resetIfRequested()
            UITestingSupport.stubImageHostIfRequested()
        #endif
        let window = UIWindow(windowScene: scene)
        self.window = window
        let container = Self.container ?? makeContainer(scene: scene, window: window)
        container.attach(window: window)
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

    private func makeContainer(scene: UIWindowScene, window: UIWindow) -> AppDIContainer {
        let container = AppDIContainer(screenPixelSize: scene.screen.nativeBounds.size, window: window)
        Self.container = container
        prepareDependencies {
            container.installLiveClients(into: &$0)
            #if DEBUG
                UITestingSupport.installClientsIfRequested(into: &$0)
            #endif
        }
        return container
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
