import Domain
import Foundation

struct SearchPhotoDTO: Decodable {
    let total: Int
    let results: [PhotoDTO]
}

extension SearchPhotoDTO {
    func toDomain() -> ThemePhotoPage {
        ThemePhotoPage(total: total, photos: results.map { $0.toDomain() })
    }
}
