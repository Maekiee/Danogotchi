import ComposableArchitecture
import SwiftUI

/// 화면 제목, 온보딩에서는 오른쪽에 내 사진 버튼
struct SearchThemeHeader: View {
    let store: StoreOf<SearchThemeFeature>

    var body: some View {
        Text("배경 테마를 골라주세요")
            .font(AppFont.screenTitle)
            .foregroundStyle(AppColor.textPrimary)
            .padding(.trailing, 44 + AppSpacing.space8)
            .frame(maxWidth: .infinity, alignment: .leading)
            // 버튼은 제목 줄의 높이를 늘리지 않는다
            .overlay(alignment: .trailing) {
                if store.mode == .onboarding {
                    SearchThemeMyPhotoButton(store: store, minSize: 44)
                        .imageScale(.large)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
            }
            .padding(.top, AppSpacing.space16)
            .padding(.horizontal, AppSpacing.space20)
    }
}
