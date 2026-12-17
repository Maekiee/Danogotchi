import Foundation
import ImageIO

/// 번들의 시트 PNG를 읽음
@MainActor
enum SpriteSheetLoader {
    /// body마다 파일을 다시 읽고 디코딩하지 않게 재사용, 메모리가 부족하면 시스템이 비움
    private static let cache = NSCache<NSString, CGImage>()

    static func sheet(named name: String) -> CGImage? {
        if let cached = cache.object(forKey: name as NSString) { return cached }
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        cache.setObject(sheet, forKey: name as NSString)
        return sheet
    }
}
