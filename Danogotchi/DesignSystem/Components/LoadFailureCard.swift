import SwiftUI

/// 학습 기록을 불러오지 못했을 때의 안내와 다시 시도 버튼
public struct LoadFailureCard: View {
    let onRetry: () -> Void

    public init(onRetry: @escaping () -> Void) {
        self.onRetry = onRetry
    }

    public var body: some View {
        SectionContainer {
            Image(systemName: "exclamationmark.circle").font(.largeTitle)
                .accessibilityHidden(true)
            SectionHeading(
                title: String(localized: "기록을 불러오지 못했어요"),
                subtitle: String(localized: "잠시 후 다시 시도해 주세요. 저장된 학습 기록은 그대로 남아 있어요.")
            )
            Button("다시 시도", action: onRetry)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(AppColor.primary)
        }
    }
}

#if DEBUG
    #Preview("LoadFailureCard") {
        LoadFailureCard {}
            .foregroundStyle(AppColor.textPrimary)
            .padding(AppSpacing.space20)
            .background(AppColor.background)
    }
#endif
