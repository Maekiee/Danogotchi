import ComposableArchitecture
import PhotosUI
import SwiftUI

/// 사진 고르기와 테마 지정 버튼
struct PhotoThemeBottomBar: View {
    @Bindable var store: StoreOf<PhotoThemeFeature>

    var body: some View {
        // PhotosPicker의 라벨 클로저는 메인 격리가 아니라 store를 미리 읽음
        let pickerTitle = store.previewImage == nil ? String(localized: "사진첩에서 사진 고르기") : String(localized: "다른 사진 고르기")
        VStack(spacing: AppSpacing.space12) {
            PhotosPicker(selection: $store.pickedItem, matching: .images) {
                CapsuleLabel(
                    title: pickerTitle,
                    foreground: AppColor.white,
                    background: AppColor.black.opacity(0.55)
                )
            }
            .buttonStyle(.plain)

            Button {
                store.send(.confirmTapped)
            } label: {
                CapsuleLabel(
                    title: String(localized: "이미지 테마로 지정"),
                    foreground: store.canConfirm ? AppColor.white : AppColor.gray45,
                    background: store.canConfirm ? AppColor.black : AppColor.gray30
                )
            }
            .disabled(!store.canConfirm)
            .buttonStyle(.plain)
        }
        .padding(.horizontal, AppSpacing.space20)
        .padding(.bottom, AppSpacing.space20)
        // 사진을 고른 뒤에는 버튼이 자를 사진을 많이 가리지 않게 한다
        .dynamicTypeSize(...(store.previewImage == nil ? .accessibility5 : .accessibility1))
    }
}

private struct CapsuleLabel: View {
    let title: String
    let foreground: Color
    let background: Color

    var body: some View {
        Text(title)
            .font(AppFont.title3)
            .centeredLinesWhenEnlarged()
            .padding(AppSpacing.space8)
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundColor(foreground)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.radius20))
            .contentShape(RoundedRectangle(cornerRadius: AppRadius.radius20))
    }
}
