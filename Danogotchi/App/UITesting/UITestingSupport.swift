#if DEBUG
import CoreData
import Foundation
import UIKit

/// UI 테스트 전용 — 실행 인자로 첫 설치 상태를 만든다
enum UITestingSupport {
    /// AppDIContainer가 만들어지기 전에 호출해야 한다
    static func resetIfRequested() {
        guard ProcessInfo.processInfo.arguments.contains("-uiTestingReset") else { return }
        if let domain = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: domain)
        }

        let fileManager = FileManager.default
        let storePath = NSPersistentContainer.defaultDirectoryURL().appendingPathComponent("Model.sqlite").path
        for suffix in ["", "-wal", "-shm"] {
            try? fileManager.removeItem(atPath: storePath + suffix)
        }
        if let support = try? fileManager.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                              appropriateFor: nil, create: false) {
            try? fileManager.removeItem(at: support.appendingPathComponent("ThemeImage"))
        }
    }

    /// 온보딩을 건너뛰고 여행 단어장을 학습 중인 메인 화면 상태를 만든다
    static func seedMainFlowIfRequested(container: AppDIContainer) {
        guard ProcessInfo.processInfo.arguments.contains("-uiTestingMainFlow") else { return }
        do {
            try container.seedMainFlowForUITesting()
        } catch {
            assertionFailure("UI 테스트 시드 실패: \(error)")
        }
    }

    /// 테마만 고른 상태(펫 없음)를 만든다 — 온보딩이 알 선택 화면부터 이어진다
    static func seedThemeSelectedIfRequested(container: AppDIContainer) {
        guard ProcessInfo.processInfo.arguments.contains("-uiTestingThemeSelected") else { return }
        do {
            try container.seedThemeSelectedForUITesting()
        } catch {
            assertionFailure("UI 테스트 시드 실패: \(error)")
        }
    }

    /// 단색 이미지를 실제 테마 파일로 깐다 — 화면 모드가 바뀌어도 카드 뒤 배경이 같아야 하는 테스트용
    static func seedSolidThemeIfRequested(container: AppDIContainer) {
        guard ProcessInfo.processInfo.arguments.contains("-uiTestingSolidTheme") else { return }
        do {
            guard let data = solidImagePNG() else { throw CocoaError(.fileWriteUnknown) }
            try container.seedThemeImageForUITesting(data)
        } catch {
            assertionFailure("UI 테스트 시드 실패: \(error)")
        }
    }

    /// 메인 흐름 시드 위에 펫 상태를 덧씌운다 — 레벨업 직전 또는 사망
    static func seedPetStateIfRequested(container: AppDIContainer) {
        let arguments = ProcessInfo.processInfo.arguments
        do {
            if arguments.contains("-uiTestingPetLevelUpReady") { try container.seedPetLevelUpReadyForUITesting() }
            if arguments.contains("-uiTestingPetDead") { try container.seedDeadPetForUITesting() }
        } catch {
            assertionFailure("UI 테스트 시드 실패: \(error)")
        }
    }

    /// 첫 설치 상태로 실행한 UI 테스트는 네트워크를 가짜로 바꾼다. -uiTestingLiveNetwork면 실제 서버를 쓴다
    private static var usesFakeNetwork: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        return arguments.contains("-uiTestingReset") && !arguments.contains("-uiTestingLiveNetwork")
    }

    /// 테마 검색은 기본 빈 결과, -uiTestingThemeResults면 고정 사진 2페이지를 받는다
    static func makeSearchThemeRepositoryIfRequested() -> SearchThemeRepository? {
        guard usesFakeNetwork else { return nil }
        if ProcessInfo.processInfo.arguments.contains("-uiTestingThemeResults") { return FixedSearchThemeRepository() }
        return EmptySearchThemeRepository()
    }

    /// 단어장은 실제 서버 대신 고정 데이터에서 받는다
    static func makeRemoteVocabBookRepositoryIfRequested() -> RemoteVocabBookRepository? {
        guard usesFakeNetwork else { return nil }
        return FixedRemoteVocabBookRepository()
    }

    /// 고정 사진 결과의 이미지 요청(uitest.local)을 단색 PNG로 응답한다 — 썸네일·테마 저장이 모두 URLSession.shared를 쓴다
    static func stubImageHostIfRequested() {
        guard usesFakeNetwork else { return }
        URLProtocol.registerClass(StubImageURLProtocol.self)
    }

    /// 위치 조회 없이 비 오는 날씨를 받는다
    static func makeFetchCurrentWeatherUseCaseIfRequested() -> FetchCurrentWeatherUseCase? {
        guard ProcessInfo.processInfo.arguments.contains("-uiTestingWeather") else { return nil }
        return FixedWeatherUseCase()
    }

    /// 첫 답안 기록만 실패시킨다 — 저장 실패 알림과 재시도 흐름용
    static func wrapEarnExperienceUseCaseIfRequested(_ useCase: EarnExperienceUseCase) -> EarnExperienceUseCase {
        guard ProcessInfo.processInfo.arguments.contains("-uiTestingQuizSaveFailsOnce") else { return useCase }
        return FailingOnceEarnExperienceUseCase(wrapped: useCase)
    }

    fileprivate static func solidImagePNG() -> Data? {
        let size = CGSize(width: 10, height: 20)
        return UIGraphicsImageRenderer(size: size).image { context in
            UIColor(red: 0.2, green: 0.45, blue: 0.75, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }.pngData()
    }

    /// 주제마다 고정 UUID 단어 20개 — 학습 한 세트(20문제)를 채운다
    static func vocabs(key: VocabBookKey) -> [Vocab] {
        let topicIndex = FixedRemoteVocabBookRepository.topics.firstIndex(of: key.topic) ?? 0
        return (1...20).compactMap { index in
            UUID(uuidString: String(format: "00000000-0000-0000-%04ld-%012ld", topicIndex, index)).map {
                Vocab(id: $0, word: "\(key.topic.rawValue)\(index)", meaning: "\(key.topic.title) 뜻 \(index)",
                      bookType: key.topic, level: key.level, partOfSpeech: .noun, sourceWordId: nil,
                      createAt: Date(timeIntervalSince1970: Double(index)))
            }
        }
    }
}

private struct FixedRemoteVocabBookRepository: RemoteVocabBookRepository {
    static let topics: [BookTopic] = [.travel, .business, .emotion, .life]

    func fetchBooks() async throws -> [RemoteVocabBook] {
        Self.topics.enumerated().map { order, topic in
            RemoteVocabBook(key: VocabBookKey(topic: topic, level: .a1), wordCount: 20, order: order)
        }
    }

    func fetchVocabs(key: VocabBookKey) async throws -> [Vocab] {
        UITestingSupport.vocabs(key: key)
    }
}

private struct EmptySearchThemeRepository: SearchThemeRepository {
    func searchPhotos(query: String, page: Int) async throws -> SearchPhotoEntity {
        SearchPhotoEntity(total: 0, totalPages: 0, results: [])
    }
}

/// id에 쿼리·페이지가 드러나 검색과 다음 페이지 요청을 화면에서 구분할 수 있다
private struct FixedSearchThemeRepository: SearchThemeRepository {
    static let pageSize = 6
    static let totalPages = 2

    func searchPhotos(query: String, page: Int) async throws -> SearchPhotoEntity {
        let total = Self.pageSize * Self.totalPages
        guard page <= Self.totalPages else { return SearchPhotoEntity(total: total, totalPages: Self.totalPages, results: []) }
        let results = (0..<Self.pageSize).map { index -> PhotoEntity in
            let url = "https://\(StubImageURLProtocol.host)/\(page)-\(index)"
            // 세로로 긴 비율이라 첫 페이지만으로도 화면을 넘겨 스크롤이 생긴다
            return PhotoEntity(id: "\(query)-\(page)-\(index)", width: 100, height: 200,
                               urls: ImageURLEntity(raw: url, small: url, full: url, regular: url, thumb: url))
        }
        return SearchPhotoEntity(total: total, totalPages: Self.totalPages, results: results)
    }
}

private final class StubImageURLProtocol: URLProtocol, @unchecked Sendable {
    static let host = "uitest.local"

    override static func canInit(with request: URLRequest) -> Bool { request.url?.host == host }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let data = UITestingSupport.solidImagePNG(),
              let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil,
                                             headerFields: ["Content-Type": "image/png"]) else {
            client?.urlProtocol(self, didFailWithError: URLError(.cannotDecodeContentData))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private struct FixedWeatherUseCase: FetchCurrentWeatherUseCase {
    @MainActor func getWeather() async throws -> CurrentWeather {
        CurrentWeather(cityName: "Seoul", temperature: 20, feelsLike: 20, humidity: 80,
                       weatherType: .rain, description: "rain", iconCode: "10d")
    }
}

private final class FailingOnceEarnExperienceUseCase: EarnExperienceUseCase {
    private let wrapped: EarnExperienceUseCase
    private var hasFailed = false

    init(wrapped: EarnExperienceUseCase) {
        self.wrapped = wrapped
    }

    func record(_ answer: QuizAnswer) throws -> Int {
        guard hasFailed else {
            hasFailed = true
            // PersistenceError가 아니라 재시도 가능한 실패로 분류된다
            throw CocoaError(.fileWriteUnknown)
        }
        return try wrapped.record(answer)
    }

    func commit(earned: Int, correct: Int, total: Int) throws -> ExperienceGain {
        try wrapped.commit(earned: earned, correct: correct, total: total)
    }
}
#endif
