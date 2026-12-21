import Foundation

struct ThemeImageViewData: Equatable, Identifiable {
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
}
