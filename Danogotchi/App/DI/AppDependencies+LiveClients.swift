import ComposableArchitecture

extension AppDependencies {
    /// 모든 기능 클라이언트의 live 값 설치, 앱 시작 때 한 번 호출
    func installLiveClients(into values: inout DependencyValues) {
        installThemeClients(into: &values)
        installOnboardingClients(into: &values)
        installMainClients(into: &values)
        installLibraryClients(into: &values)
        installQuizClients(into: &values)
        installSettingClients(into: &values)
    }
}
