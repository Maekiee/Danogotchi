import ComposableArchitecture
import DesignSystem
import Domain
import PhotosUI
import SwiftUI

/// 사진 고르기와 테마 지정 버튼
struct PhotoThemeBottomBar: View {
    @Bindable var store: StoreOf<PhotoThemeFeature>
    @Binding var crop: PhotoThemeCrop?

    var body: some View {
        let pickerTitle = store.pickerTitle
        VStack(spacing: AppSpacing.space12) {
            PhotosPicker(selection: $store.pickedItem.sending(\.photoPicked), matching: .images) {
                CapsuleLabel(
                    title: pickerTitle,
                    foreground: AppColor.white,
                    background: AppColor.black.opacity(0.55)
                )
            }
            .buttonStyle(.plain)
            ConfirmButton(store: store, crop: $crop)
        }
        .padding(.horizontal, AppSpacing.space20)
        .padding(.bottom, AppSpacing.space20)
        .dynamicTypeSize(...(store.previewImage == nil ? .accessibility5 : .accessibility1))
    }
}

/// 스크롤마다 바뀌는 영역을 이 뷰만 읽어서 나머지 화면은 다시 계산하지 않는다
private struct ConfirmButton: View {
    let store: StoreOf<PhotoThemeFeature>
    @Binding var crop: PhotoThemeCrop?

    var body: some View {
        let canConfirm = store.canConfirm && crop != nil
        Button {
            if let crop { store.send(.confirmButtonTapped(crop)) }
        } label: {
            CapsuleLabel(
                title: String(localized: "이미지 테마로 지정"),
                foreground: canConfirm ? AppColor.white : AppColor.gray45,
                background: canConfirm ? AppColor.black : AppColor.gray30
            )
        }
        .disabled(!canConfirm)
        .buttonStyle(.plain)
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
            .foregroundStyle(foreground)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.radius20))
            .contentShape(RoundedRectangle(cornerRadius: AppRadius.radius20))
    }
}
