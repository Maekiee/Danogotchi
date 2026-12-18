import ComposableArchitecture
import PhotosUI
import SwiftUI

struct PhotoThemeView: View {
    @Bindable var store: StoreOf<PhotoThemeFeature>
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
                PhotoThemeEmptyState()
                    .frame(maxHeight: .infinity)
                    // 접근성 글자 크기에서는 안내가 아래 버튼과 겹치지 않게 버튼 자리를 비운다
                    .safeAreaInset(edge: .bottom) {
                        if dynamicTypeSize.isAccessibilitySize { PhotoThemeBottomBar(store: store).hidden() }
                    }
            }

            if store.isLoading || store.isSaving {
                ZStack {
                    Color.black.opacity(0.25).ignoresSafeArea()
                    ProgressView().tint(.white).scaleEffect(1.4)
                }
            }
        }
        .overlay(alignment: .bottom) { PhotoThemeBottomBar(store: store) }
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
