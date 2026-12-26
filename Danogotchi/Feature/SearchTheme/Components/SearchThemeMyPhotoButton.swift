import ComposableArchitecture
import DesignSystem
import SwiftUI

/// 내 사진을 배경으로 지정하는 화면을 여는 버튼
struct SearchThemeMyPhotoButton: View {
    let store: StoreOf<SearchThemeFeature>
    var minSize: CGFloat?

    var body: some View {
        Button {
            store.send(.myPhotoButtonTapped)
        } label: {
            Image(systemName: "photo.on.rectangle")
                .frame(minWidth: minSize, minHeight: minSize)
        }
        .tint(AppColor.textPrimary)
        .accessibilityLabel("내 사진으로 지정")
        .accessibilityIdentifier("searchTheme.myPhoto")
        .disabled(store.saveStatus == .saving)
    }
}
