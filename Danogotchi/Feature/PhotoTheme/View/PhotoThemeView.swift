import ComposableArchitecture
import PhotosUI
import SwiftUI

struct PhotoThemeView: View {
    @Bindable
    var store: StoreOf<PhotoThemeFeature>
    let targetAspectRatio: CGFloat

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let image = store.previewImage {
                PhotoCropView(image: image) { rect in
                    store.send(.cropChanged(rect, image))
                }
                .aspectRatio(targetAspectRatio, contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .ignoresSafeArea()
            } else {
                emptyState
                    .frame(maxHeight: .infinity)
                    // 접근성 글자 크기에서는 안내가 아래 버튼과 겹치지 않게 버튼 자리를 비운다
                    .safeAreaInset(edge: .bottom) {
                        if dynamicTypeSize.isAccessibilitySize { bottomBar.hidden() }
                    }
            }

            if store.isLoading || store.isSaving {
                ZStack {
                    Color.black.opacity(0.25).ignoresSafeArea()
                    ProgressView().tint(.white).scaleEffect(1.4)
                }
            }
        }
        .overlay(alignment: .bottom) {
            // 사진을 고른 뒤에는 버튼이 자를 사진을 많이 가리지 않게 한다
            bottomBar.dynamicTypeSize(...(store.previewImage == nil ? .accessibility5 : .accessibility1))
        }
        .onAppear {
            CrashReporter.screenDidAppear("PhotoThemeView")
            store.send(.appeared)
        }
        .disabled(store.isSaving || store.isLoading)
        .photosPicker(
            isPresented: $store.isPickerPresented,
            selection: $store.pickedItem,
            matching: .images
        )
        .alert($store.scope(state: \.alert, action: \.alert))
        .navigationTitle("내 사진으로 지정")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationBarBackButtonHidden(store.isSaving)
        .toolbar {
            if store.showsCloseButton {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        store.send(.closeButtonTapped)
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .disabled(store.isSaving)
                    .accessibilityIdentifier("photoTheme.close")
                }
            }
        }
    }
}

private extension PhotoThemeView {
    var emptyState: some View {
        VStack(spacing: AppSpacing.space12) {
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 44))
                .foregroundColor(AppColor.gray45)
            Text("배경으로 쓸 사진을 골라주세요")
                .font(AppFont.body)
                .foregroundColor(AppColor.textSecondary)
                .centeredLinesWhenEnlarged()
        }
        .padding(.horizontal, AppSpacing.space20)
    }

    var bottomBar: some View {
        // PhotosPicker의 라벨 클로저는 메인 격리가 아니라 store를 미리 읽음
        let pickerTitle = store.previewImage == nil ? String(localized: "사진첩에서 사진 고르기") : String(localized: "다른 사진 고르기")
        return VStack(spacing: AppSpacing.space12) {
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

// MARK: - Preview

#if DEBUG
    #Preview("PhotoThemeView") {
        PhotoThemeView(
            store: Store(initialState: PhotoThemeFeature.State()) {
                PhotoThemeFeature()
            } withDependencies: {
                $0.photoThemeClient.save = { _, _ in }
                $0.photoThemeClient.reportError = { _ in }
                $0.photoThemeClient.previewPixelSize = { 2556 }
            },
            targetAspectRatio: 1179 / 2556
        )
    }
#endif
