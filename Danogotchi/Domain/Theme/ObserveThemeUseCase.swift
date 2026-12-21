import Foundation

@MainActor
protocol ObserveThemeUseCase: Sendable {
    /// 배경 이미지 파일 URL과 변경분 방출, 저장된 이미지가 없으면 nil
    func execute() -> AsyncStream<URL?>
}

final class DefaultObserveThemeUseCase: ObserveThemeUseCase {
    private let themeImageRepository: ThemeImageRepository
    private let onRestoreFailed: (Error) -> Void

    init(
        themeImageRepository: ThemeImageRepository,
        onRestoreFailed: @escaping (Error) -> Void = { _ in }
    ) {
        self.themeImageRepository = themeImageRepository
        self.onRestoreFailed = onRestoreFailed
    }

    func execute() -> AsyncStream<URL?> {
        let images = themeImageRepository.storedImageChanged
        Task { [themeImageRepository, onRestoreFailed] in
            await Self.restoreIfNeeded(themeImageRepository, onFailure: onRestoreFailed)
        }
        return images
    }

    private static func restoreIfNeeded(
        _ themeImageRepository: ThemeImageRepository,
        onFailure: (Error) -> Void
    ) async {
        guard themeImageRepository.storedImageFileURL() == nil,
              let rawUrl = themeImageRepository.lastSelectedRawUrl else { return }
        do {
            try await themeImageRepository.replace(rawUrl: rawUrl)
        } catch {
            onFailure(error)
        }
    }
}
