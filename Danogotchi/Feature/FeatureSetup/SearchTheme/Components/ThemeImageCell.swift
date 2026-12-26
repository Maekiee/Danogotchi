import DesignSystem
import Domain
import SwiftUI
import Util

/// 배경 테마 검색 결과 사진 한 칸
struct ThemeImageCell: View {
    let item: ThemePhoto
    let isSelected: Bool
    let loader: RemoteImageLoader

    @State private var loaded: CGImage?

    private var image: CGImage? {
        loaded ?? URL(string: item.smallURL).flatMap(loader.cachedImage)
    }

    var body: some View {
        AppColor.imagePlaceholder
            .overlay {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFill()
                }
            }
            .overlay {
                if isSelected {
                    AppColor.black.opacity(0.3)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .resizable()
                        .padding(1)
                        .foregroundStyle(AppColor.appWhite)
                        .frame(width: 24, height: 24)
                        .background(AppColor.black, in: Circle())
                        .padding(AppSpacing.space8)
                        .accessibilityHidden(true)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.radius12))
            .roundedBorder(isSelected ? AppColor.appWhite : .clear, width: AppBorder.thick, radius: AppRadius.radius12)
            .contentShape(Rectangle())
            .task(id: item.smallURL) {
                guard let url = URL(string: item.smallURL) else { return }
                let image = await loader.load(url: url)
                guard !Task.isCancelled else { return }
                loaded = image
            }
    }
}
