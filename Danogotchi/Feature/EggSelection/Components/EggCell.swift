import SwiftUI

/// 알 선택 한 칸. 펫 종류가 없는 칸은 준비중으로 그린다
struct EggCell: View {
    let item: EggItem

    var body: some View {
        Group {
            if let type = item.petType {
                // 그림은 칸 위쪽에 붙는다
                PetSpriteView(sheetName: type.sheetName(level: 0), clip: .idle, stillFrameIndex: 1)
                    .aspectRatio(1, contentMode: .fit)
                    .padding(.horizontal, AppSpacing.space8)
                    .frame(maxHeight: .infinity, alignment: .top)
            } else {
                Text("준비중")
                    .font(AppFont.label)
                    .foregroundStyle(AppColor.gray60)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.horizontal, AppSpacing.space8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .roundedBorder(
            item.isSelected ? AppColor.textPrimary : AppColor.gray30, width: AppBorder.regular, radius: AppRadius.radius16
        )
        .opacity(item.isComingSoon ? 0.4 : 1)
        .contentShape(Rectangle())
    }
}
