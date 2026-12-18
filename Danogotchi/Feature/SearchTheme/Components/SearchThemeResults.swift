import ComposableArchitecture
import SwiftUI

/// 검색 결과 사진 목록, 결과 없음과 저장 중 표시를 겹쳐 보인다
struct SearchThemeResults: View {
    let store: StoreOf<SearchThemeFeature>
    let loader: RemoteImageLoader

    var body: some View {
        WaterfallColumns(items: store.images, aspectRatio: \.aspectRatio) {
            store.send(.endReached)
        } cell: { image in
            let isSelected = image.themeImageUrl == store.selectedThemeURL
            Button {
                store.send(.imageTapped(image))
            } label: {
                ThemeImageCell(item: image, isSelected: isSelected, loader: loader)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("searchTheme.cell.\(image.id)")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
        .id(store.query)
        .allowsHitTesting(!store.isSaving)
        .overlay {
            if store.isEmptyResult {
                Text("검색 결과가 없습니다")
                    .font(AppFont.footnote)
                    .foregroundStyle(AppColor.textPrimary)
                    .centeredLinesWhenEnlarged()
                    .padding(.horizontal, AppSpacing.space20)
            }
            if store.isSaving {
                ProgressView()
                    .controlSize(.large)
                    .tint(AppColor.textPrimary)
            }
        }
    }
}
