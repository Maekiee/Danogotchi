import Domain
import Foundation

struct PhotoDTO: Decodable {
    let id: String
    let width: Int
    let height: Int
    let urls: ImageURLDTO
}

extension PhotoDTO {
    func toDomain() -> ThemePhoto {
        ThemePhoto(id: id, width: width, height: height, rawURL: urls.raw, smallURL: urls.small)
    }
}
