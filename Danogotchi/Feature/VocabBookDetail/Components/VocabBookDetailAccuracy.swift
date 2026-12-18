import SwiftUI

/// 큰 숫자로 보이는 정답률, 소수점 아래는 버린다
struct VocabBookDetailAccuracy: View {
    let accuracy: Double

    var body: some View {
        let percent = Int(accuracy * 100)
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(verbatim: "\(percent)")
                .font(AppFont.largeDisplay)
            Text(verbatim: "%")
                .font(AppFont.scaled(.bold, size: 14, relativeTo: .footnote))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(percent)%"))
        .accessibilityAddTraits(.isStaticText)
    }
}
