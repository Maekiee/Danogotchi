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
