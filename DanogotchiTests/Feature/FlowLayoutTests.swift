import CoreGraphics
@testable import FeatureSetup
import Testing

struct FlowLayoutTests {
    @Test("폭이 모자라면 다음 줄로 넘기고, 줄 높이는 가장 큰 항목을 따른다") func wrapsToNextLineWhenWidthRunsOut() {
        let sizes = [CGSize(width: 40, height: 20), CGSize(width: 40, height: 30), CGSize(width: 40, height: 20)]

        let frames = FlowLayout.frames(of: sizes, maxWidth: 100, spacing: 10, lineSpacing: 5)

        #expect(frames.map(\.origin) == [.zero, CGPoint(x: 50, y: 0), CGPoint(x: 0, y: 35)])
    }

    @Test("폭보다 큰 항목도 줄의 첫 자리에 둔다") func keepsOversizedItemAtLineStart() {
        let frames = FlowLayout.frames(of: [CGSize(width: 200, height: 20)], maxWidth: 100, spacing: 10, lineSpacing: 5)

        #expect(frames.map(\.origin) == [.zero])
    }
}
