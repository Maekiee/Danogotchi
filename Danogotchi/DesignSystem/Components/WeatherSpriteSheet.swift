import Foundation

struct WeatherSpriteSheet: Decodable {
    struct Clip: Decodable {
        let name: String
        let row: Int
        let frameCount: Int
        let fps: Double
        let loop: Bool
    }

    let frameWidth: Int
    let frameHeight: Int
    let clips: [Clip]

    static let manifest: Self? = {
        guard let url = Bundle.main.url(forResource: "weather", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }()

    func clip(_ type: WeatherType) -> Clip? {
        clips.first { $0.name == type.rawValue }
    }

    func unitRects(of clip: Clip, sheetPixelSize: CGSize) -> [CGRect] {
        guard frameWidth > 0, frameHeight > 0 else { return [] }

        let columns = sheetPixelSize.width / CGFloat(frameWidth)
        let rows = sheetPixelSize.height / CGFloat(frameHeight)
        guard columns >= 1, rows >= 1,
              clip.row >= 0, CGFloat(clip.row) < rows,
              clip.frameCount > 0, CGFloat(clip.frameCount) <= columns else { return [] }

        return (0..<clip.frameCount).map { column in
            CGRect(
                x: CGFloat(column) * CGFloat(frameWidth) / sheetPixelSize.width,
                y: CGFloat(clip.row) * CGFloat(frameHeight) / sheetPixelSize.height,
                width: CGFloat(frameWidth) / sheetPixelSize.width,
                height: CGFloat(frameHeight) / sheetPixelSize.height
            )
        }
    }
}
