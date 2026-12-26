import Foundation

/// 가장 위에 보이는 화면, 같은 화면이 새로 열리면 instance로 구분
struct VisibleScreen: Equatable {
    let name: String
    var instance: UUID?
}
