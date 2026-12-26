import SwiftUI

/// 섹션 제목과 부제
public struct SectionHeading: View {
    let title: String
    let subtitle: String?

    public init(title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.space4) {
            Text(title).font(AppFont.title3)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle).font(AppFont.footnote)
                    .foregroundStyle(AppColor.textSecondary)
            }
        }
    }
}

#if DEBUG
    #Preview("SectionHeading") {
        VStack(alignment: .leading, spacing: AppSpacing.space20) {
            SectionHeading(title: "10월 7일 (화)", subtitle: "단어 5개 · 정답률 60% · 퀴즈 1회")
            SectionHeading(title: "부제가 없는 제목")
        }
        .foregroundStyle(AppColor.textPrimary)
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
