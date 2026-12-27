import ComposableArchitecture
import FeatureStudyStats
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
                        AppRootView(appDelegate: appDelegate)
                    }
                #else
                    AppRootView(appDelegate: appDelegate)
                #endif
            }
            .modifier(SceneLifecycleLogger())
        }
    }
}
