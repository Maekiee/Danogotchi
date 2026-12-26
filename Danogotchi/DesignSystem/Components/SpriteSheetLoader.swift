import Foundation
import ImageIO

/// 번들의 시트 PNG를 읽음
@MainActor
public enum SpriteSheetLoader {
    private static let cache = NSCache<NSString, CGImage>()

    public static func sheet(named name: String) -> CGImage? {
        if let cached = cache.object(forKey: name as NSString) { return cached }
        guard let url = Bundle.module.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        cache.setObject(sheet, forKey: name as NSString)
        return sheet
    }
}
