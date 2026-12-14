@testable import Danogotchi
import Foundation
import Testing

private struct TestEndpoint: Endpoint {
    let baseURL: String
    var path: String { "/v1/search" }
    var method: HTTPMethod { .get }
    var headers: [String: String] { ["X-Test": "header"] }
    var queryItems: [URLQueryItem]? { [URLQueryItem(name: "query", value: "cat & dog 한글")] }
}

@Suite(.tags(.integration))
final class ApiClientTests {
    private struct Payload: Decodable { let value: String }

    @Test func requestEncodesQueryAndHeadersAndDecodesJSON() async throws {
        let fixture = try makeClient { request in
            #expect(request.httpMethod == "GET")
            #expect(request.value(forHTTPHeaderField: "X-Test") == "header")
            #expect(request.url?.path == "/v1/search")
            let url = try #require(request.url)
            let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
            #expect(components.queryItems?.first?.value == "cat & dog 한글")
            return (200, Data(#"{"value":"ok"}"#.utf8))
        }
        defer { fixture.cleanup() }
        let value = try await fixture.client.request(TestEndpoint(baseURL: fixture.url.absoluteString), responseType: Payload.self)
        #expect(value.value == "ok")
    }

    @Test func malformedJSONReturnsDecodingError() async throws {
        let fixture = try makeClient { _ in (200, Data("not json".utf8)) }
        defer { fixture.cleanup() }
        do {
            _ = try await fixture.client.request(TestEndpoint(baseURL: fixture.url.absoluteString), responseType: Payload.self)
            Issue.record("Expected decoding error")
        } catch NetworkError.decoding { } catch { Issue.record("Unexpected error: \(error)") }
    }

    @Test func nonSuccessHTTPResponsesAreNotDecodedAsSuccess() async throws {
        for status in [400, 401, 403, 404, 503] {
            let fixture = try makeClient { _ in (status, Data(#"{"errors":["test failure"]}"#.utf8)) }
            defer { fixture.cleanup() }
            do {
                _ = try await fixture.client.request(TestEndpoint(baseURL: fixture.url.absoluteString), responseType: Payload.self)
                Issue.record("Expected HTTP error for \(status)")
            } catch let error as NetworkError {
                switch (status, error) {
                case let (400, .badRequest(messages)), let (403, .forbidden(messages)), let (404, .notFound(messages)):
                    #expect(messages == ["test failure"])
                case (401, .unauthorized): break
                case let (503, .serviceUnavailable(code)): #expect(code == 503)
                default: Issue.record("Unexpected error: \(error)")
                }
            } catch { Issue.record("Unexpected error: \(error)") }
        }
    }

    @Test func dataReturnsOriginalBytes() async throws {
        let bytes = Data([0, 1, 2, 255])
        let fixture = try makeClient { _ in (200, bytes) }
        defer { fixture.cleanup() }
        let result = try await fixture.client.data(from: fixture.url)
        #expect(result == bytes)
    }

    @Test func dataRejectsHTTPFailure() async throws {
        let fixture = try makeClient { _ in (503, Data("unavailable".utf8)) }
        defer { fixture.cleanup() }
        do {
            _ = try await fixture.client.data(from: fixture.url)
            Issue.record("Expected failure")
        } catch { #expect(error is NetworkError) }
    }

    @Test func dataPreservesTransportFailure() async throws {
        let fixture = try makeClient { _ in throw URLError(.notConnectedToInternet) }
        defer { fixture.cleanup() }
        do {
            _ = try await fixture.client.data(from: fixture.url)
            Issue.record("Expected failure")
        } catch let NetworkError.transport(error) {
            #expect(error.code == .notConnectedToInternet)
        } catch { Issue.record("Unexpected error: \(error)") }
    }

    /// 오프라인 판정(CrashReportPolicy)이 transport만 보므로 request도 URLError를 그대로 감싸야 한다
    @Test func requestPreservesTransportFailure() async throws {
        let fixture = try makeClient { _ in throw URLError(.notConnectedToInternet) }
        defer { fixture.cleanup() }
        do {
            _ = try await fixture.client.request(TestEndpoint(baseURL: fixture.url.absoluteString), responseType: Payload.self)
            Issue.record("Expected failure")
        } catch let NetworkError.transport(error) {
            #expect(error.code == .notConnectedToInternet)
        } catch { Issue.record("Unexpected error: \(error)") }
    }

    private func makeClient(
        handler: @escaping StubURLProtocol.Handler
    ) throws -> (client: DefaultApiClient, url: URL, cleanup: () -> Void) {
        let host = UUID().uuidString.lowercased() + ".example.test"
        let url = try #require(URL(string: "https://" + host))
        StubURLProtocol.register(host: host, handler: handler)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        return (DefaultApiClient(session: session), url, {
            session.invalidateAndCancel()
            StubURLProtocol.remove(host: host)
        })
    }
}
