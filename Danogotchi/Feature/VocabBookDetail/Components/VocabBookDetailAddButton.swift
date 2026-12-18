import ComposableArchitecture
import SwiftUI

/// 오른쪽 아래에 떠 있는 단어 추가 버튼
struct VocabBookDetailAddButton: View {
    let store: StoreOf<VocabBookDetailFeature>

    var body: some View {
        Button {
            store.send(.addButtonTapped)
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(AppColor.onInverse)
                .frame(width: 48, height: 48)
                .background(AppColor.inverse, in: Circle())
        }
        .accessibilityIdentifier("bookDetail.add")
        .padding(.trailing, AppSpacing.space20)
        .padding(.bottom, AppSpacing.space24)
    }
}
