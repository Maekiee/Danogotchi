import ComposableArchitecture
import SwiftUI

/// 퀴즈를 닫는 왼쪽 위 버튼
struct QuizCloseButton: View {
    let store: StoreOf<QuizFeature>

    var body: some View {
        Button {
            store.send(.closeButtonTapped)
        } label: {
            Image(systemName: "xmark")
                .imageScale(.large)
                .frame(width: 44, height: 44)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .tint(AppColor.textPrimary)
        .accessibilityIdentifier("quiz.close")
        .padding(.leading, AppSpacing.space12)
    }
}
