import CoreGraphics
import Observation

/// 화면의 실제 픽셀 크기, 루트 화면이 배치될 때 정해지므로 만들 때가 아니라 쓸 때 읽는다
@MainActor
@Observable
final class ScreenSize {
    var pixels = CGSize.zero
}
