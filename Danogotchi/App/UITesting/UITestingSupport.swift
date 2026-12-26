#if DEBUG
    import ComposableArchitecture
    import CoreData
    import Domain
    import DomainTesting
    import FeatureMain
    import FeatureQuiz
    import FeatureStudyStats
    import Foundation
    import ImageIO
    import UniformTypeIdentifiers

    /// UI 테스트 전용, 실행 인자로 첫 설치 상태 생성
    @MainActor
    enum UITestingSupport {
        /// 첫 설치 상태로 초기화, AppDIContainer 생성 전 호출 필수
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

        /// 요청된 시나리오의 클라이언트 대체 값 설치, live 값을 넣은 뒤 호출
        static func installClientsIfRequested(into values: inout DependencyValues) {
            if let client = makeCalendarClientIfRequested() { values.calendarClient = client }
            if let client = makeStudyStatsClientIfRequested() { values.studyStatsClient = client }
            stubWeatherIfRequested(&values.petClient)
            failFirstQuizRecordIfRequested(&values.quizClient)
        }

        /// 위치 조회 없는 날씨, 기본 실패(날씨 숨김)·인자 지정 시 비
        private static func stubWeatherIfRequested(_ client: inout PetClient) {
            guard usesFakeNetwork else { return }
            let isRainy = ProcessInfo.processInfo.arguments.contains("-uiTestingWeather")
            client.fetchWeather = {
                guard isRainy else { throw URLError(.notConnectedToInternet) }
                return .rain
            }
        }

        /// 첫 답안 기록만 실패 처리, 저장 실패·재시도 흐름 테스트용
        private static func failFirstQuizRecordIfRequested(_ client: inout QuizClient) {
            guard ProcessInfo.processInfo.arguments.contains("-uiTestingQuizSaveFailsOnce") else { return }
            let hasFailed = LockIsolated(false)
            client.record = { [record = client.record] answer in
                guard hasFailed.value else {
                    hasFailed.setValue(true)
                    throw CocoaError(.fileWriteUnknown)
                }
                return try record(answer)
            }
        }

        /// 온보딩을 건너뛴 메인 화면 상태 생성
        static func seedMainFlowIfRequested(container: AppDIContainer) {
            guard ProcessInfo.processInfo.arguments.contains("-uiTestingMainFlow") else { return }
            do {
                try container.seedMainFlowForUITesting()
            } catch {
                assertionFailure("UI 테스트 시드 실패: \(error)")
            }
        }

        /// 테마만 고른 상태 생성(펫 없음)
        static func seedThemeSelectedIfRequested(container: AppDIContainer) {
            guard ProcessInfo.processInfo.arguments.contains("-uiTestingThemeSelected") else { return }
            do {
                try container.seedThemeSelectedForUITesting()
            } catch {
                assertionFailure("UI 테스트 시드 실패: \(error)")
            }
        }

        /// 단색 이미지를 배경 테마로 저장
        static func seedSolidThemeIfRequested(container: AppDIContainer) {
            guard ProcessInfo.processInfo.arguments.contains("-uiTestingSolidTheme") else { return }
            do {
                guard let data = solidImagePNG() else { throw CocoaError(.fileWriteUnknown) }
                try container.seedThemeImageForUITesting(data)
            } catch {
                assertionFailure("UI 테스트 시드 실패: \(error)")
            }
        }

        /// 레벨업 직전 또는 사망 상태의 펫 생성
        static func seedPetStateIfRequested(container: AppDIContainer) {
            let arguments = ProcessInfo.processInfo.arguments
            do {
                if arguments.contains("-uiTestingPetLevelUpReady") { try container.seedPetLevelUpReadyForUITesting() }
                if arguments.contains("-uiTestingPetDead") { try container.seedDeadPetForUITesting() }
            } catch {
                assertionFailure("UI 테스트 시드 실패: \(error)")
            }
        }

        private static var usesFakeNetwork: Bool {
            let arguments = ProcessInfo.processInfo.arguments
            return arguments.contains("-uiTestingReset") && !arguments.contains("-uiTestingLiveNetwork")
        }

        /// 테마 검색 결과, 기본 빈 결과·인자 지정 시 고정 사진 2페이지
        static func makeSearchThemeRepositoryIfRequested() -> SearchThemeRepository? {
            guard usesFakeNetwork else { return nil }
            let hasResults = ProcessInfo.processInfo.arguments.contains("-uiTestingThemeResults")
            return MockSearchThemeRepository(searchPhotosHandler: { query, page in
                hasResults ? themePhotoPage(query: query, page: page) : ThemePhotoPage(total: 0, photos: [])
            })
        }

        /// 고정 데이터를 주는 단어장 저장소
        static func makeRemoteVocabBookRepositoryIfRequested() -> RemoteVocabBookRepository? {
            guard usesFakeNetwork else { return nil }
            return MockRemoteVocabBookRepository(
                fetchBooksHandler: {
                    remoteTopics.enumerated().map { order, topic in
                        RemoteVocabBook(key: VocabBookKey(topic: topic, level: .a1), wordCount: 20, order: order)
                    }
                },
                fetchVocabsHandler: { vocabs(key: $0) }
            )
        }

        /// 고정 사진의 이미지 요청에 단색 PNG 응답
        static func stubImageHostIfRequested() {
            guard usesFakeNetwork else { return }
            URLProtocol.registerClass(StubImageURLProtocol.self)
        }

        fileprivate nonisolated static func solidImagePNG() -> Data? {
            let (width, height) = (30, 60)
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: nil, width: width, height: height,
                                          bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            context.setFillColor(red: 0.2, green: 0.45, blue: 0.75, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            let data = NSMutableData()
            guard let image = context.makeImage(),
                  let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
            CGImageDestinationAddImage(destination, image, nil)
            return CGImageDestinationFinalize(destination) ? data as Data : nil
        }

        /// 검색어·페이지를 id에 담은 사진 6장, 2페이지까지
        private nonisolated static func themePhotoPage(query: String, page: Int) -> ThemePhotoPage {
            let (pageSize, pageCount) = (6, 2)
            let photos: [ThemePhoto] = page > pageCount ? [] : (0..<pageSize).map { index in
                let url = "https://\(StubImageURLProtocol.host)/\(page)-\(index)"
                return ThemePhoto(id: "\(query)-\(page)-\(index)", width: 100, height: 200, rawURL: url, smallURL: url)
            }
            return ThemePhotoPage(total: pageSize * pageCount, photos: photos)
        }

        private nonisolated static let remoteTopics: [BookTopic] = [.travel, .business, .emotion, .life]

        /// 주제별 고정 UUID 단어 20개
        nonisolated static func vocabs(key: VocabBookKey) -> [Vocab] {
            let topicIndex = remoteTopics.firstIndex(of: key.topic) ?? 0
            return (1...20).compactMap { index in
                UUID(uuidString: String(format: "00000000-0000-0000-%04ld-%012ld", topicIndex, index)).map {
                    Vocab(id: $0, word: "\(key.topic.rawValue)\(index)", meaning: "\(key.topic.title) 뜻 \(index)",
                          bookType: key.topic, level: key.level, partOfSpeech: .noun, sourceWordId: nil,
                          createAt: Date(timeIntervalSince1970: Double(index)))
                }
            }
        }
    }

    // swiftlint:disable:next concurrency_escape_hatch - URLProtocol 상속에 필요, 바뀌는 상태 없음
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
#endif
