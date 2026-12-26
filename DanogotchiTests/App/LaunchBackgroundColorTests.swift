import DesignSystem
import SwiftUI
import Testing

final class LaunchBackgroundColorTests {
    /// 시작 화면은 앱 번들의 색만 쓸 수 있어 같은 색이 App과 DesignSystem에 하나씩 있음
    @Test(arguments: [ColorScheme.light, .dark])
    func launchScreenColorMatchesFirstScreen(colorScheme: ColorScheme) {
        var environment = EnvironmentValues()
        environment.colorScheme = colorScheme

        #expect(Color("backgroundColor", bundle: .main).resolve(in: environment) == AppColor.background.resolve(in: environment))
    }
}
