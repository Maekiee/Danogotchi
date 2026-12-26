import Foundation

/// 배경 사진 검색 결과 한 쪽과 전체 개수
public struct ThemePhotoPage: Equatable, Sendable {
    public let total: Int
    public let photos: [ThemePhoto]

    public init(total: Int, photos: [ThemePhoto]) {
        self.total = total
        self.photos = photos
    }
}
