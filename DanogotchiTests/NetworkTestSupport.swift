@testable import Danogotchi
import Foundation
import Testing

/// 실제 DefaultApiClient가 baseURL host로 보내는 요청을 handler가 받는다 — 리포지토리 통합 테스트용
func makeStubbedApiClient(
    baseURL: String,
    handler: @escaping StubURLProtocol.Handler
) throws -> (client: DefaultApiClient, cleanup: () -> Void) {
    let host = try #require(URL(string: baseURL)?.host, "baseURL에 host가 없다: \(baseURL)")
    StubURLProtocol.register(host: host, handler: handler)
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubURLProtocol.self]
    let session = URLSession(configuration: configuration)
    return (DefaultApiClient(session: session), {
        session.invalidateAndCancel()
        StubURLProtocol.remove(host: host)
    })
}

/// host별 핸들러로 응답을 꾸민다 — ApiClientTests·RemoteImageLoaderTests·리포지토리 통합 테스트가 함께 쓴다
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    typealias Handler = (URLRequest) throws -> (Int, Data)
    private static let lock = NSLock()
    private static var handlers: [String: Handler] = [:]

    static func register(host: String, handler: @escaping Handler) {
        lock.lock()
        defer { lock.unlock() }
        handlers[host] = handler
    }

    static func remove(host: String) {
        lock.lock()
        defer { lock.unlock() }
        handlers.removeValue(forKey: host)
    }

    override static func canInit(with _: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.lock.lock()
        let handler = request.url?.host.flatMap { Self.handlers[$0] }
        Self.lock.unlock()
        do {
            // 테스트 밖(URL 로딩 스레드)에서 도는 코드라 #require 대신 오류로 실패를 넘긴다
            guard let url = request.url, let handler else { throw URLError(.unsupportedURL) }
            let (status, data) = try handler(request)
            guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil) else {
                throw URLError(.badServerResponse)
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
