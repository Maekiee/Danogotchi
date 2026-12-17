import ComposableArchitecture
import SwiftUI

@main
struct DanogotchiApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            Group {
                #if DEBUG
                    if let store = UITestingSupport.studyStatsStore {
                        StudyStatsFlowView(store: store)
                    } else {
                        appView
                    }
                #else
                    appView
                #endif
            }
            .modifier(SceneLifecycleLogger())
        }
    }

    private var appView: some View {
        let main = appDelegate.container.makeMainDIContainer()
        return AppView(
            store: appDelegate.store,
            screenAspectRatio: main.makeSettingDIContainer().screenAspectRatio,
            backgroundMaxPixelSize: main.backgroundMaxPixelSize
        )
    }
}
