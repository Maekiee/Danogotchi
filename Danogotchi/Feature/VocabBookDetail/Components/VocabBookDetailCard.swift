import SwiftUI

/// 단어 카드. 나의 단어장은 더보기, 다른 단어장은 저장 버튼을 보인다
struct VocabBookDetailCard: View {
    let item: LearningVocab
    let isMyBook: Bool
    let onMore: () -> Void
    let onSave: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                if let partOfSpeech = item.cardPartOfSpeech {
                    Text(verbatim: partOfSpeech)
                        .font(AppFont.label)
                        .foregroundStyle(AppColor.black)
                        .padding(.horizontal, AppSpacing.space12)
                        .frame(minHeight: 24)
                        .roundedBorder(AppColor.black, width: AppBorder.regular, radius: AppRadius.radius12)
                }
                Spacer()
                Group {
                    if isMyBook {
                        Button(action: onMore) {
                            Image(systemName: "ellipsis")
                                .imageScale(.large)
                                .foregroundStyle(AppColor.black)
                                .frame(minHeight: 24)
                                .contentShape(Rectangle().inset(by: -AppSpacing.space16))
                                .accessibilityLabel("\(item.cardTitle) 더보기")
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("bookDetail.more.\(item.cardTitle)")
                    } else {
                        Button(action: onSave) {
                            Image(systemName: item.isSaved ? "bookmark.fill" : "bookmark")
                                .imageScale(.large)
                                .foregroundStyle(AppColor.black)
                                .contentShape(Rectangle().inset(by: -AppSpacing.space16))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("bookDetail.save.\(item.cardTitle)")
                        .accessibilityLabel("\(item.cardTitle) 저장")
                        .accessibilityValue(item.isSaved ? "저장됨" : "저장 안 됨")
                    }
                }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
            .frame(height: isAccessibilitySize ? nil : 24)
            Spacer(minLength: AppSpacing.space8)
            AdaptiveStack(
                horizontal: HStackLayout(alignment: .bottom, spacing: AppSpacing.space8),
                vertical: VStackLayout(alignment: .leading, spacing: AppSpacing.space8)
            ) {
                VStack(alignment: .leading, spacing: AppSpacing.space6) {
                    Text(verbatim: item.cardTitle)
                        .font(AppFont.title1)
                        .lineLimit(isAccessibilitySize ? nil : 2)
                    Group {
                        if isAccessibilitySize {
                            Text(verbatim: item.cardSubtitle)
                            Text("\(item.learningCount)번 학습")
                        } else {
                            HStack(spacing: 0) {
                                Text(verbatim: item.cardSubtitle)
                                Text(" · \(item.learningCount)번 학습")
                            }
                            .lineLimit(1)
                        }
                    }
                    .font(AppFont.footnote)
                }
                if !isAccessibilitySize { Spacer(minLength: 0) }
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text(verbatim: "\(item.accuracyPercent)")
                        .font(AppFont.largeDisplay)
                    Text(verbatim: "%")
                        .font(AppFont.scaled(.bold, size: 14, relativeTo: .footnote))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "\(item.accuracyPercent)%"))
                .accessibilityAddTraits(.isStaticText)
                .layoutPriority(1)
            }
            .foregroundStyle(AppColor.black)
        }
        .padding(.horizontal, AppSpacing.space18)
        .padding(.top, AppSpacing.space18)
        .padding(.bottom, AppSpacing.space20)
        .frame(minHeight: 168)
        .background(AppColor.pastel(for: item.cardTitle), in: RoundedRectangle(cornerRadius: AppRadius.radius20))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("bookDetail.cell.\(item.cardTitle)")
    }

    private var isAccessibilitySize: Bool { dynamicTypeSize.isAccessibilitySize }
}

#if DEBUG
    #Preview("VocabBookDetailCard") {
        VStack(spacing: AppSpacing.space16) {
            VocabBookDetailCard(item: LearningVocab(word: .mock(), learningCount: 3, accuracy: 0.66),
                                isMyBook: true, onMore: {}, onSave: {})
            VocabBookDetailCard(item: LearningVocab(word: .mock(), learningCount: 0, accuracy: 0, isSaved: true),
                                isMyBook: false, onMore: {}, onSave: {})
        }
        .padding(AppSpacing.space16)
        .background(AppColor.background)
    }
#endif
