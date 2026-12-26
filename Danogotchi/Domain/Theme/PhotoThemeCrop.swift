import CoreGraphics

/// 회전 보정된 원본 기준 정규화 영역, 0...1 밖은 검은 여백
public struct PhotoThemeCrop: Equatable, Sendable {
    public let rect: CGRect

    public init?(_ rect: CGRect) {
        guard [rect.origin.x, rect.origin.y, rect.size.width, rect.size.height,
               rect.maxX, rect.maxY].allSatisfy(\.isFinite),
            rect.size.width > 0, rect.size.height > 0,
            rect.minX < 1, rect.maxX > 0,
            rect.minY < 1, rect.maxY > 0 else { return nil }
        self.rect = rect
    }
}
