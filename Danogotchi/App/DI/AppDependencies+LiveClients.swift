import ComposableArchitecture

extension AppDependencies {
    /// 모든 기능 클라이언트의 live 값 설치, 앱 시작 때 한 번 호출
    func installLiveClients(into values: inout DependencyValues) {
        values.photoThemeClient = makePhotoThemeClient()
        values.searchThemeClient = makeSearchThemeClient()
        installOnboardingClients(into: &values)
        installMainClients(into: &values)
        installLibraryClients(into: &values)
        installQuizClients(into: &values)
        installSettingClients(into: &values)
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
