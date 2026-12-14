import SwiftUI

/// 단어 카드. 나의 단어장은 더보기, 다른 단어장은 저장 버튼을 보인다
struct VocabBookDetailCard: View {
    let item: VocabDisplayInfo
    let isMyBook: Bool
    let onMore: () -> Void
    let onSave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                if let partOfSpeech = item.cardPartOfSpeech {
                    Text(verbatim: partOfSpeech)
                        .font(AppFont.label)
                        .foregroundStyle(AppColor.black)
                        .padding(.horizontal, AppSpacing.space12)
                        .frame(height: 24)
                        .roundedBorder(AppColor.black, width: AppBorder.regular, radius: AppRadius.radius12)
                }
                Spacer()
                if isMyBook { moreButton } else { saveButton }
            }
            .frame(height: 24)
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: AppSpacing.space8) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: item.cardTitle)
                        .font(AppFont.title1)
                        .lineLimit(2)
                    HStack(spacing: 0) {
                        Text(verbatim: item.cardSubtitle)
                        Text(" · \(item.learningCount)번 학습")
                    }
                    .font(AppFont.footnote)
                    .lineLimit(1)
                }
                Spacer(minLength: 0)
                accuracy
                    .layoutPriority(1)
            }
            .foregroundStyle(AppColor.black)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, AppSpacing.space20)
        .frame(height: 168)
        .background(AppColor.pastel(for: item.cardTitle), in: RoundedRectangle(cornerRadius: AppRadius.radius20))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("bookDetail.cell.\(item.cardTitle)")
    }

    /// 소수점 아래는 버린다
    private var accuracyPercent: Int { Int(item.accuracy * 100) }

    private var accuracy: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(verbatim: "\(accuracyPercent)")
                .font(AppFont.largeDisplay)
            Text(verbatim: "%")
                .font(AppFont.font(.bold, size: 14))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(accuracyPercent)%"))
        .accessibilityAddTraits(.isStaticText)
    }

    private var moreButton: some View {
        Button(action: onMore) {
            Image(systemName: "ellipsis")
                .imageScale(.large)
                .foregroundStyle(AppColor.black)
                .frame(minHeight: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("bookDetail.more.\(item.cardTitle)")
    }

    private var saveButton: some View {
        Button(action: onSave) {
            Image(systemName: item.isSaved ? "bookmark.fill" : "bookmark")
                .imageScale(.large)
                .foregroundStyle(AppColor.black)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("bookDetail.save.\(item.cardTitle)")
        .accessibilityLabel("\(item.cardTitle) 저장")
        .accessibilityValue(item.isSaved ? "저장됨" : "저장 안 됨")
    }
}

#if DEBUG
    #Preview("VocabBookDetailCard") {
        let word = Vocab(id: UUID(), word: "apple", meaning: "사과", bookType: .myBook, level: nil,
                         partOfSpeech: .noun, sourceWordId: nil, createAt: Date())
        VStack(spacing: AppSpacing.space16) {
            VocabBookDetailCard(item: VocabDisplayInfo(word: word, learningCount: 3, accuracy: 0.66),
                                isMyBook: true, onMore: {}, onSave: {})
            VocabBookDetailCard(item: VocabDisplayInfo(word: word, learningCount: 0, accuracy: 0, isSaved: true),
                                isMyBook: false, onMore: {}, onSave: {})
        }
        .padding(AppSpacing.space16)
        .background(AppColor.background)
    }
#endif
