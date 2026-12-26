import DesignSystem
import SwiftUI

/// 통계 공통 스타일 (차트 비율·색)
enum StudyStatsStyle {
    static func percent(_ numerator: Int, _ denominator: Int) -> String {
        guard denominator > 0 else { return "—" }
        return "\(Int((Double(numerator) / Double(denominator) * 100).rounded()))%"
    }

    static func color(_ index: Int) -> Color {
        let colors = [AppColor.primary, AppColor.sage, AppColor.sky, AppColor.lavender, AppColor.gray45]
        return colors[index % colors.count]
    }
}
