import ComposableArchitecture
import Domain
import FeatureSetup
import Foundation

extension AppDependencies {
    /// 온보딩·설정이 함께 쓰는 배경 테마 화면의 클라이언트 live 값 설치
    func installThemeClients(into values: inout DependencyValues) {
        values.searchThemeClient = .live(
            searchThemeUseCase: DefaultSearchThemeUseCase(repository: searchThemeRepository),
            saveThemeUseCase: DefaultSaveThemeUseCase(
                themeImageRepository: makeThemeImageRepository(),
                analytics: analytics
            ),
            reportError: reportError
        )
        values.photoThemeClient = .live(
            savePhotoThemeUseCase: DefaultSavePhotoThemeUseCase(
                themeImageRepository: makeThemeImageRepository(),
                analytics: analytics
            ),
            previewPixelSize: { [screenSize] in Int(screenSize.pixels.height) },
            reportError: reportError
        )
    }
}
