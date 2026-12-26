import DesignSystem
import Domain
import SwiftUI

/// 단어장 카드, 화살표 버튼만 누를 수 있다
struct VocabTopicCard: View {
    let book: VocabBookStatus
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Image(decorative: book.key.topic.icon)
                    .renderingMode(.template)
                    .foregroundStyle(AppColor.textPrimary)
                Spacer()
                Button(action: action) {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(AppColor.textPrimary)
                        .frame(width: 40, height: 40)
                        .overlay(Capsule().strokeBorder(AppColor.textPrimary, lineWidth: 2))
                        .contentShape(Rectangle().inset(by: -AppSpacing.space2))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("library.book.\(book.key.id)")
                .accessibilityLabel(Text(verbatim: book.key.topic.title))
                .accessibilityValue(book.isActive ? Text("학습중") : Text(verbatim: ""))
            }
            Spacer(minLength: AppSpacing.space8)
            HStack(spacing: AppSpacing.space8) {
                Text(verbatim: book.key.topic.title)
                    .font(AppFont.largeDisplay)
                    .foregroundStyle(AppColor.textPrimary)
                if book.isActive {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(AppColor.textPrimary)
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(AppSpacing.space16)
        .frame(minHeight: 144)
        .background(book.key.topic.color, in: RoundedRectangle(cornerRadius: AppRadius.radius20))
    }
}

#if DEBUG
    #Preview("VocabTopicCard") {
        VStack(spacing: AppSpacing.space16) {
            VocabTopicCard(book: VocabBookStatus(key: VocabBookKey(topic: .myBook, level: nil), isActive: false)) {}
            VocabTopicCard(book: VocabBookStatus(key: VocabBookKey(topic: .travel, level: .a1), isActive: true)) {}
        }
        .padding(AppSpacing.space16)
        .background(AppColor.background)
    }
#endif
