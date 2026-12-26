import Foundation

/// 배경 후보 사진 한 장
public struct ThemePhoto: Equatable, Identifiable, Sendable {
    public let id: String
    let width: Int
    let height: Int
    public let rawURL: String
    public let smallURL: String

    public init(id: String, width: Int, height: Int, rawURL: String, smallURL: String) {
        self.id = id
        self.width = width
        self.height = height
        self.rawURL = rawURL
        self.smallURL = smallURL
    }

    public var aspectRatio: Double { Double(height) / Double(width) }
}
