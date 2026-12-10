import Foundation

struct ThemeImageViewData: Hashable {
    let id: String
    let thumbnailUrl: String
    let themeImageUrl: String
    let aspectRatio: CGFloat
    
    init(from entity: PhotoEntity) {
        id = entity.id
        thumbnailUrl = entity.urls.small
        themeImageUrl = entity.urls.raw
        aspectRatio = CGFloat(entity.height) / CGFloat(entity.width)
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id
    }
}
