import Core
import Domain
import Foundation
import OSLog
import Util

@MainActor
public final class DefaultThemeImageRepository {
    /// 내려받을 이미지 포맷, 선언 순서대로 시도
    private enum Format: String, CaseIterable {
        case heic
        case webp
    }

    private static let quality = 85

    private let apiClient: ApiClient
    private let storage: ImageFileStorage
    private let userSettings: UserSettingsRepository
    private let targetPixelSize: () -> CGSize

    public init(
        apiClient: ApiClient,
        storage: ImageFileStorage,
        userSettings: UserSettingsRepository,
        targetPixelSize: @escaping () -> CGSize
    ) {
        self.apiClient = apiClient
        self.storage = storage
        self.userSettings = userSettings
        self.targetPixelSize = targetPixelSize
    }
}

extension DefaultThemeImageRepository: ThemeImageRepository {
    public var storedImageChanged: AsyncStream<URL?> {
        let fileNames = userSettings.themeImageFileNameChanges
        let (stream, continuation) = AsyncStream.makeStream(of: URL?.self, bufferingPolicy: .bufferingNewest(1))
        let task = Task { [storage] in
            for await fileName in fileNames {
                continuation.yield(fileName.flatMap { storage.existingFileURL(fileName: $0) })
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in task.cancel() }
        return stream
    }

    public var lastSelectedRawUrl: String? {
        userSettings.currentThemeUrl
    }

    public func storedImageFileURL() -> URL? {
        guard let fileName = userSettings.currentThemeImageFileName else { return nil }
        return storage.existingFileURL(fileName: fileName)
    }

    /// 검색 테마 저장·사라진 배경 복구 공용
    public func replace(rawUrl: String) async throws {
        try await performReplace(rawUrl: rawUrl)
        CrashReporter.log("theme: save_url")
    }

    public func replace(imageData: Data, crop: PhotoThemeCrop) async throws {
        try await performReplace(imageData: imageData, crop: crop)
        CrashReporter.log("theme: save_photo")
    }
}

extension DefaultThemeImageRepository {
    /// 새 배경 저장 후 기존 파일 삭제, 순서 변경 금지
    private func performReplace(rawUrl: String) async throws {
        let (data, fileExtension) = try await fetchImageData(rawUrl: rawUrl)

        let fileName = UUID().uuidString + "." + fileExtension
        try DomainError.wrappingStorage { try storage.save(data, fileName: fileName) }

        userSettings.currentThemeImageFileName = fileName
        userSettings.currentThemeUrl = rawUrl

        storage.removeAllExcept(fileName: fileName)
    }

    /// 사진 저장 후 rawUrl 삭제, 순서 변경 금지
    private func performReplace(imageData: Data, crop: PhotoThemeCrop) async throws {
        let (data, fileExtension) = try await Self.render(imageData, crop: crop, targetPixelSize: targetPixelSize())

        let fileName = UUID().uuidString + "." + fileExtension
        try DomainError.wrappingStorage { try storage.save(data, fileName: fileName) }

        userSettings.currentThemeImageFileName = fileName
        userSettings.currentThemeUrl = nil

        storage.removeAllExcept(fileName: fileName)
    }

    /// HEIC 실패 시 WebP로 재시도, 실제 받은 타입의 확장자 반환
    private func fetchImageData(rawUrl: String) async throws -> (Data, String) {
        var lastError: Error = NetworkError.invalidURL

        for format in Format.allCases {
            try Task.checkCancellation()

            guard let url = makeImageURL(rawUrl: rawUrl, format: format) else {
                lastError = NetworkError.invalidURL
                continue
            }

            do {
                let data = try await apiClient.data(from: url)

                guard let fileExtension = await Self.validate(data) else {
                    throw NetworkError.transport(URLError(.cannotDecodeContentData))
                }
                return (data, fileExtension)
            } catch {
                lastError = error
                AppLogger.network.failure("테마 이미지 \(format.rawValue) 내려받기 실패", error)
            }
        }

        throw DomainError.network(underlying: lastError)
    }

    /// 이미지 합성은 무거워 메인 밖에서 실행
    @concurrent private static func render(
        _ data: Data,
        crop: PhotoThemeCrop,
        targetPixelSize: CGSize
    ) async throws -> (data: Data, fileExtension: String) {
        try ThemeImageRenderer.render(data: data, crop: crop, targetPixelSize: targetPixelSize)
    }

    /// 이미지 디코딩 확인은 무거워 메인 밖에서 실행
    @concurrent private static func validate(_ data: Data) async -> String? {
        ImageDecoder.validate(data)
    }

    /// 화면 크기로 센터 크롭된 이미지 URL 생성
    private func makeImageURL(rawUrl: String, format: Format) -> URL? {
        guard var components = URLComponents(string: rawUrl) else { return nil }
        let size = targetPixelSize()
        let transformationItems = [
            URLQueryItem(name: "w", value: String(Int(size.width))),
            URLQueryItem(name: "h", value: String(Int(size.height))),
            URLQueryItem(name: "fit", value: "crop"),
            URLQueryItem(name: "crop", value: "center"),
            URLQueryItem(name: "fm", value: format.rawValue),
            URLQueryItem(name: "q", value: String(Self.quality))
        ]
        let transformationNames = Set(transformationItems.map(\.name))
        components.queryItems = (components.queryItems ?? []).filter {
            !transformationNames.contains($0.name)
        } + transformationItems
        return components.url
    }
}
