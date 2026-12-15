import Foundation

struct PetSpriteSheet: Decodable {
    struct Clip: Decodable {
        let name: String
        let row: Int
        let frameCount: Int
        let fps: Double
        let loop: Bool
        let restFrames: Int?
        let cycleSeconds: Double?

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

    static let manifest: Self? = {
        guard let url = Bundle.main.url(forResource: "pet", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }()

    func clip(_ clip: PetSpriteClip) -> Clip? {
        clips.first { $0.name == clip.rawValue }
    }

    func unitRects(of clip: Clip, sheetPixelSize: CGSize) -> [CGRect] {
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
