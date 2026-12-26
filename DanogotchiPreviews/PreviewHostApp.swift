import FeatureMain
import SwiftUI

/// Preview를 띄우는 앱, 글꼴·이미지·문구만 담음, `FeatureMain`을 링크하면 TCA가 두 벌 올라와 Preview가 죽음, import는 CI의 의존 검사용
@main
struct PreviewHostApp: App {
    var body: some Scene {
        WindowGroup { EmptyView() }
    }
}
