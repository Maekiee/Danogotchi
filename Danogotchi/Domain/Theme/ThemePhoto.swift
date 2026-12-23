import Foundation

/// 배경 후보 사진 한 장
struct ThemePhoto: Equatable, Identifiable {
    let id: String
    let width: Int
    let height: Int
    let rawURL: String
    let smallURL: String

    var aspectRatio: Double { Double(height) / Double(width) }
}
