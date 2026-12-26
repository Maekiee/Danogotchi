import ConcurrencyExtras
import Foundation

// host별 핸들러로 응답을 꾸민다 — ApiClientTests·RemoteImageLoaderTests·리포지토리 통합 테스트가 함께 쓴다
// swiftlint:disable:next concurrency_escape_hatch - URLProtocol 상속에 필요, 핸들러는 LockIsolated로 보호
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    typealias Handler = @Sendable (URLRequest) throws -> (Int, Data)
    private static let handlers = LockIsolated<[String: Handler]>([:])

    static func register(host: String, handler: @escaping Handler) {
        handlers.withValue { $0[host] = handler }
    }

    static func remove(host: String) {
        handlers.withValue { $0[host] = nil }
    }

    override static func canInit(with _: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let handler = request.url?.host.flatMap { Self.handlers.value[$0] }
        do {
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
