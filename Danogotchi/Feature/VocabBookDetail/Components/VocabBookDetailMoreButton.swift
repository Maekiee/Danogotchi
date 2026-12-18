import SwiftUI

/// 나의 단어장 카드의 더보기 버튼
struct VocabBookDetailMoreButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "ellipsis")
                .imageScale(.large)
                .foregroundStyle(AppColor.black)
                .frame(minHeight: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("bookDetail.more.\(title)")
    }
}
