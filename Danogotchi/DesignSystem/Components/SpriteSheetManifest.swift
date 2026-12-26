import Foundation

/// 스프라이트 시트 매니페스트(json), 클립마다 시트의 한 행을 쓴다
public struct SpriteSheetManifest: Decodable, Sendable {
    public struct Clip: Decodable, Sendable {
        let name: String
        let row: Int
        let frameCount: Int
        public let fps: Double
        public let loop: Bool
        var restFrames: Int?
        var cycleSeconds: Double?

        func playbackOrder(of frames: [CGRect]) -> [CGRect] {
            guard let rest = restFrames, rest > 0, rest < frames.count,
                  let cycle = cycleSeconds, cycle > 0, fps > 0 else { return frames }

            let tail = frames.count - rest
            let repeats = max(1, Int(((cycle * fps - Double(tail)) / Double(rest)).rounded()))
            return (0..<repeats).flatMap { _ in frames.prefix(rest) } + frames.suffix(tail)
        }
    }

    let frameWidth: Int
    let frameHeight: Int
    let clips: [Clip]

    static let pet = load("pet")
    public static let weather = load("weather")

    private static func load(_ resource: String) -> Self? {
        guard let url = Bundle.module.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }

    public func clip(named name: String) -> Clip? {
        clips.first { $0.name == name }
    }

    public func unitRects(of clip: Clip, sheetPixelSize: CGSize) -> [CGRect] {
        guard frameWidth > 0, frameHeight > 0 else { return [] }

        let columns = sheetPixelSize.width / CGFloat(frameWidth)
        let rows = sheetPixelSize.height / CGFloat(frameHeight)
        guard columns >= 1, rows >= 1,
              clip.row >= 0, CGFloat(clip.row) < rows,
              clip.frameCount > 0, CGFloat(clip.frameCount) <= columns else { return [] }

        return (0..<clip.frameCount).map { column in
            CGRect(x: CGFloat(column) / columns,
                   y: CGFloat(clip.row) / rows,
                   width: 1 / columns,
                   height: 1 / rows)
        }
    }
}
