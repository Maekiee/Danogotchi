import ComposableArchitecture
import DesignSystem
import Domain
import PhotosUI
import SwiftUI

struct PhotoThemeView: View {
    @Bindable var store: StoreOf<PhotoThemeFeature>
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.screenPixelSize) private var screenPixelSize

    @State private var crop: PhotoThemeCrop?

    var body: some View {
        ZStack {
            AppColor.black.ignoresSafeArea()

            if let image = store.previewImage {
                PhotoCropView(image: image) { crop = PhotoThemeCrop($0) }
                    .aspectRatio(screenPixelSize.width / screenPixelSize.height, contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .ignoresSafeArea()
            } else {
                VStack(spacing: AppSpacing.space12) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 44))
                        .foregroundStyle(AppColor.gray45)
                        .accessibilityHidden(true)
                    Text("배경으로 쓸 사진을 골라주세요")
                        .font(AppFont.body)
                        .foregroundStyle(AppColor.textSecondary)
                        .centeredLinesWhenEnlarged()
                }
                .padding(.horizontal, AppSpacing.space20)
                .frame(maxHeight: .infinity)
                .safeAreaInset(edge: .bottom) {
                    if dynamicTypeSize.isAccessibilitySize { PhotoThemeBottomBar(store: store, crop: .constant(nil)).hidden() }
                }
            }

            if store.isBusy {
                ZStack {
                    AppColor.black.opacity(0.25).ignoresSafeArea()
                    ProgressView().tint(AppColor.white).scaleEffect(1.4)
                }
            }
        }
        .overlay(alignment: .bottom) { PhotoThemeBottomBar(store: store, crop: $crop) }
        .onAppear { store.send(.appeared) }
        .onChange(of: store.previewImage) { crop = nil }
        .disabled(store.isBusy)
        .photosPicker(
            isPresented: $store.isPickerPresented,
            selection: $store.pickedItem.sending(\.photoPicked),
            matching: .images
        )
        .alert($store.scope(\.$alert, action: \.alert))
        .navigationTitle("내 사진으로 지정")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationBarBackButtonHidden(store.saveStatus == .saving)
        .toolbar {
            if store.showsCloseButton {
                ToolbarItem(placement: .topBarLeading) {
                    Button("사진 선택 닫기", systemImage: "xmark") { store.send(.closeButtonTapped) }
                        .disabled(store.saveStatus == .saving)
                        .accessibilityIdentifier("photoTheme.close")
                }
            }
        }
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
            }
        )
    }
#endif
