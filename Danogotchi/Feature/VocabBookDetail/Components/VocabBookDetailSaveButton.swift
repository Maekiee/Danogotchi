import SwiftUI

/// 다른 단어장 카드의 저장 버튼
struct VocabBookDetailSaveButton: View {
    let title: String
    let isSaved: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                .imageScale(.large)
                .foregroundStyle(AppColor.black)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("bookDetail.save.\(title)")
        .accessibilityLabel("\(title) 저장")
        .accessibilityValue(isSaved ? "저장됨" : "저장 안 됨")
    }
}
