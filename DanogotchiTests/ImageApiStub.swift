@testable import Danogotchi
import Foundation

actor ImageApiStub: ApiClient {
    private var responses: [Result<Data, Error>]
    private let requestReceived: TestExpectation?
    private(set) var urls: [URL] = []
    init(_ responses: [Result<Data, Error>], requestReceived: TestExpectation? = nil) {
        self.responses = responses
        self.requestReceived = requestReceived
    }

    nonisolated func request<T: Decodable & Sendable>(_: Endpoint, responseType _: T.Type) async throws -> T {
        throw URLError(.unsupportedURL)
    }

    func data(from url: URL) async throws -> Data {
        urls.append(url)
        if let requestReceived, urls.count <= requestReceived.expectedFulfillmentCount {
            requestReceived.fulfill()
        }
        guard !responses.isEmpty else { throw URLError(.badServerResponse) }
        return try responses.removeFirst().get()
    }
}
