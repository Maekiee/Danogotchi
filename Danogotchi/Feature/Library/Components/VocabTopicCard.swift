import SwiftUI

/// 단어장 카드, 화살표 버튼만 누를 수 있다
struct VocabTopicCard: View {
    let book: VocabBookCardInfo
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Image(decorative: book.key.topic.icon)
                    .renderingMode(.template)
                    .foregroundStyle(AppColor.textPrimary)
                Spacer()
                VocabTopicArrowButton(bookID: book.key.id, title: book.key.topic.title, isActive: book.isActive, action: action)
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
            VocabTopicCard(book: VocabBookCardInfo(key: VocabBookKey(topic: .myBook, level: nil), isActive: false)) {}
            VocabTopicCard(book: VocabBookCardInfo(key: VocabBookKey(topic: .travel, level: .a1), isActive: true)) {}
        }
        .padding(AppSpacing.space16)
        .background(AppColor.background)
    }
#endif
