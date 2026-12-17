import ComposableArchitecture

extension AppDependencies {
    /// 모든 기능 클라이언트의 live 값 설치, 앱 시작 때 한 번 호출
    func installLiveClients(into values: inout DependencyValues) {
        values.photoThemeClient = makePhotoThemeClient()
        values.searchThemeClient = makeSearchThemeClient()
        OnboardingDIContainer(dependencies: self).installLiveClients(into: &values)
        let main = MainDIContainer(dependencies: self)
        main.installLiveClients(into: &values)
        main.makeLibraryDIContainer().installLiveClients(into: &values)
        main.makeQuizDIContainer().installLiveClients(into: &values)
        main.makeSettingDIContainer().installLiveClients(into: &values)
    }

    /// 온보딩·설정 공용
    private func makePhotoThemeClient() -> PhotoThemeClient {
        let useCase: SavePhotoThemeUseCase = DefaultSavePhotoThemeUseCase(
            themeImageRepository: makeThemeImageRepository(),
            analytics: analytics
        )
        return PhotoThemeClient(
            save: { imageData, crop in try await useCase.execute(imageData: imageData, crop: crop) },
            reportError: reportError,
            previewPixelSize: { [screenSize] in Int(screenSize.pixels.height) }
        )
    }
}
