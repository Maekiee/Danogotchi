import SwiftUI

/// 뜻과 학습 횟수. 접근성 글자 크기에서는 두 줄로 나눈다
struct VocabBookDetailSummary: View {
    let subtitle: String
    let learningCount: Int
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Text(verbatim: subtitle)
            Text("\(learningCount)번 학습")
        } else {
            HStack(spacing: 0) {
                Text(verbatim: subtitle)
                Text(" · \(learningCount)번 학습")
            }
            .lineLimit(1)
        }
    }
}
