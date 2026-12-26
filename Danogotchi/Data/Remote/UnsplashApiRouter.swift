import Core
import Foundation

enum UnsplashApiRouter: Endpoint {
    case searchPhoto(query: String, page: Int)
    
    var baseURL: String { APIConfig.Unsplash.baseURL }
    
    var path: String {
        switch self {
        case .searchPhoto: "/search/photos"
        }
    }
    
    var method: HTTPMethod { .get }
    
    var headers: [String: String] {
        APIHeader.dict([.applicationJSON]).merging(["Authorization": "Client-ID \(APIConfig.Unsplash.apiKey)"]) { $1 }
    }
    
    var queryItems: [URLQueryItem]? {
        switch self {
        case let .searchPhoto(query, page):
            [
                URLQueryItem(name: "query", value: query),
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "per_page", value: "20"),
                URLQueryItem(name: "order_by", value: "relevant")
            ]
        }
    }
}
