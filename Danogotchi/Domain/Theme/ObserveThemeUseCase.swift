import Foundation

@MainActor
public protocol ObserveThemeUseCase: Sendable {
    /// 배경 이미지 파일 URL과 변경분 방출, 저장된 이미지가 없으면 nil
    func execute() -> AsyncStream<URL?>
}

public struct DefaultObserveThemeUseCase: ObserveThemeUseCase {
    let themeImageRepository: ThemeImageRepository
    let onRestoreFailed: @Sendable (Error) -> Void

    public init(themeImageRepository: ThemeImageRepository, onRestoreFailed: @escaping @Sendable (Error) -> Void) {
        self.themeImageRepository = themeImageRepository
        self.onRestoreFailed = onRestoreFailed
    }

    public func execute() -> AsyncStream<URL?> {
        let images = themeImageRepository.storedImageChanged
        Task { await restoreIfNeeded() }
        return images
    }

    /// 파일만 사라졌으면 마지막으로 고른 주소에서 다시 내려받음
    private func restoreIfNeeded() async {
        guard themeImageRepository.storedImageFileURL() == nil,
              let rawUrl = themeImageRepository.lastSelectedRawUrl else { return }
        do {
            try await themeImageRepository.replace(rawUrl: rawUrl)
        } catch {
            onRestoreFailed(error)
        }
    }
}
