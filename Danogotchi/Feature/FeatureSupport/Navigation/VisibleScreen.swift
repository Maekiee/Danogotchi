import Foundation

/// 가장 위에 보이는 화면, 같은 화면이 새로 열리면 instance로 구분
public struct VisibleScreen: Equatable, Sendable {
    public let name: String
    let instance: UUID?

    public init(name: String, instance: UUID? = nil) {
        self.name = name
        self.instance = instance
    }
}
