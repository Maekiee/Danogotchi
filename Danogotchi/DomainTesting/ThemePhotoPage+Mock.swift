#if DEBUG
    import Domain
    import Foundation

    extension ThemePhotoPage {
        /// 세로로 길이가 다른 사진 6장, 모두 두 쪽
        public static func mock(page: Int) -> ThemePhotoPage {
            ThemePhotoPage(total: 12, photos: (0..<6).map { index in
                ThemePhoto(
                    id: "\(page)-\(index)", width: 100, height: 120 + index * 30,
                    rawURL: "https://example.com/\(page)-\(index)", smallURL: ""
                )
            })
        }
    }
#endif
