import DesignSystem
import Domain
import SwiftUI

/// 하트 칸마다 채움 정도만큼만 색을 칠한다
struct HeartBarView: View {
    private static let slotSize: CGFloat = 20
    private static let glyphSize: CGFloat = 16

    let hearts: [PetHeartFill]

    var body: some View {
        HStack(spacing: AppSpacing.space2) {
            // swiftlint:disable:next swiftui_index_identity - 하트 칸 수는 상수라 자리가 곧 식별자
            ForEach(0..<PetState.heartCount, id: \.self) { index in
                heart
                    .foregroundStyle(AppColor.gray30)
                    .overlay(alignment: .leading) {
                        heart
                            .foregroundStyle(AppColor.error)
                            .frame(width: Self.slotSize * widthRatio(at: index), alignment: .leading)
                            .clipped()
                    }
            }
        }
    }

    // swiftlint:disable:next swiftui_view_helper - 한 body에서 바탕과 채움 두 번 쓰는 같은 하트 조각
    private var heart: some View {
        Image(systemName: "heart.fill")
            .resizable()
            .scaledToFit()
            .frame(width: Self.glyphSize, height: Self.glyphSize)
            .frame(width: Self.slotSize, height: Self.slotSize)
            .accessibilityHidden(true)
    }

    private func widthRatio(at index: Int) -> CGFloat {
        guard hearts.indices.contains(index) else { return 0 }
        return switch hearts[index] {
        case .empty: 0
        case .oneThird: 1.0 / 3
        case .half: 1.0 / 2
        case .twoThirds: 2.0 / 3
        case .full: 1
        }
    }
}

#if DEBUG
    #Preview("HeartBarView") {
        HeartBarView(hearts: [.full, .full, .twoThirds, .half, .oneThird, .empty])
            .padding(AppSpacing.space20)
            .background(AppColor.background)
    }
#endif
