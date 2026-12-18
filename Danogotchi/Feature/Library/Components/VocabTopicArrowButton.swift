import SwiftUI

/// 단어장 카드에서 유일하게 누를 수 있는 화살표 버튼
struct VocabTopicArrowButton: View {
    let bookID: String
    let title: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.right")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(AppColor.textPrimary)
                .frame(width: 40, height: 40)
                .overlay(Capsule().strokeBorder(AppColor.textPrimary, lineWidth: 2))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("library.book.\(bookID)")
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityValue(isActive ? Text("학습중") : Text(verbatim: ""))
    }
}
