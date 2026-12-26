import Foundation

public protocol ApiClient: Sendable {
    func request<T: Decodable & Sendable>(_ endpoint: Endpoint, responseType: T.Type) async throws -> T

    /// 절대 URL에서 원시 바이트 다운로드
    func data(from url: URL) async throws -> Data
}

public final class DefaultApiClient: ApiClient {
    private let session: URLSession
    
    public init(session: URLSession = .shared) {
        self.session = session
    }
    
    /// 응답 디코딩까지 호출한 쪽 actor 밖에서 실행
    @concurrent public func request<T: Decodable & Sendable>(_ endpoint: Endpoint, responseType _: T.Type) async throws -> T {
        let (data, http) = try await send(makeRequest(endpoint))
        try checkStatus(http.statusCode, data: data)

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch let error as DecodingError {
            throw NetworkError.decoding(error)
        } catch {
            throw NetworkError.unknown(error)
        }
    }
    
    public func data(from url: URL) async throws -> Data {
        let (data, http) = try await send(URLRequest(url: url))

        guard (200..<300).contains(http.statusCode) else {
            throw NetworkError.unknown(NSError(domain: "HTTPStatus", code: http.statusCode))
        }

        return data
    }

    /// 요청 전송, 연결 실패는 NetworkError로 변환
    private func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            throw NetworkError.transport(error)
        } catch {
            throw NetworkError.unknown(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw NetworkError.transport(URLError(.badServerResponse))
        }

        return (data, http)
    }

    /// 실패 상태 코드를 NetworkError로 변환
    private func checkStatus(_ statusCode: Int, data: Data) throws {
        switch statusCode {
        case 200..<300:
            break
        case 400:
            throw NetworkError.badRequest(message: messages(from: data))
        case 401:
            throw NetworkError.unauthorized
        case 403:
            throw NetworkError.forbidden(message: messages(from: data))
        case 404:
            throw NetworkError.notFound(message: messages(from: data))
        case 500..<600:
            throw NetworkError.serviceUnavailable(statusCode: statusCode)
        default:
            throw NetworkError.unknown(NSError(domain: "HTTPStatus", code: statusCode))
        }
    }

    private func makeRequest(_ endpoint: Endpoint) throws -> URLRequest {
        var components = URLComponents(string: endpoint.baseURL + endpoint.path)
        components?.queryItems = endpoint.queryItems
        
        guard let url = components?.url else { throw NetworkError.invalidURL }
        
        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.httpBody = endpoint.body
        endpoint.headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        return request
    }
    
    private func messages(from data: Data) -> [String] {
        (try? JSONDecoder().decode(ErrorResponse.self, from: data))?.errors ?? []
    }
}
