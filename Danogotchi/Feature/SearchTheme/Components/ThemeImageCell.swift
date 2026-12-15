import SwiftUI

/// 배경 테마 검색 결과 사진 한 칸
struct ThemeImageCell: View {
    let item: ThemeImageViewData
    let isSelected: Bool
    let loader: RemoteImageLoader

    @State private var loaded: UIImage?

    /// 메모리에 있으면 바로 그려 다시 나타날 때 깜빡이지 않는다
    private var image: UIImage? {
        loaded ?? URL(string: item.thumbnailUrl).flatMap(loader.cachedImage)
    }

    var body: some View {
        Color(uiColor: .systemGray5)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                }
            }
            .overlay {
                if isSelected {
                    Color.black.opacity(0.3)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .resizable()
                        // 검은 바탕이 가는 테로 보인다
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
            .task(id: item.thumbnailUrl) {
                guard let url = URL(string: item.thumbnailUrl) else { return }
                loaded = if let cached = loader.cachedImage(for: url) { cached } else { await loader.load(url: url) }
            }
    }
}
