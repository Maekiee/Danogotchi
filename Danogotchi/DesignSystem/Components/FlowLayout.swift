import SwiftUI

/// 가로로 놓다가 폭이 모자라면 다음 줄로 넘기는 배치
struct FlowLayout: Layout {
    var spacing: CGFloat = AppSpacing.space8
    var lineSpacing: CGFloat = AppSpacing.space8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let frames = Self.frames(of: sizes, maxWidth: proposal.width ?? .infinity, spacing: spacing, lineSpacing: lineSpacing)
        return CGSize(width: frames.map(\.maxX).max() ?? 0, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let frames = Self.frames(of: sizes, maxWidth: bounds.width, spacing: spacing, lineSpacing: lineSpacing)
        for (subview, frame) in zip(subviews, frames) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    /// 항목 크기를 차례로 놓은 자리. 한 줄의 높이는 그 줄에서 가장 큰 항목을 따른다
    static func frames(of sizes: [CGSize], maxWidth: CGFloat, spacing: CGFloat, lineSpacing: CGFloat) -> [CGRect] {
        var frames: [CGRect] = []
        var origin = CGPoint.zero
        var lineHeight: CGFloat = 0
        for size in sizes {
            // 줄의 첫 항목은 폭을 넘어도 그 줄에 둔다
            if origin.x > 0, origin.x + size.width > maxWidth {
                origin = CGPoint(x: 0, y: origin.y + lineHeight + lineSpacing)
                lineHeight = 0
            }
            frames.append(CGRect(origin: origin, size: size))
            origin.x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return frames
    }
}

#if DEBUG
    #Preview("FlowLayout") {
        FlowLayout {
            ForEach(["Travel", "Emotion", "Life", "Business", "My words"], id: \.self) { title in
                Text(title)
                    .font(AppFont.label)
                    .padding(.horizontal, AppSpacing.space16)
                    .padding(.vertical, AppSpacing.space8)
                    .background(AppColor.card, in: Capsule())
            }
        }
        .frame(width: 280, alignment: .leading)
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
