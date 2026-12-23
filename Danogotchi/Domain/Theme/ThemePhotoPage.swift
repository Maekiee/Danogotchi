import Foundation

/// 배경 사진 검색 결과 한 쪽과 전체 개수
struct ThemePhotoPage: Equatable {
    let total: Int
    let photos: [ThemePhoto]
}
