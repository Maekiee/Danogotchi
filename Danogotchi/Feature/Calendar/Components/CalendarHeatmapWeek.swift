import Foundation

/// 잔디 한 열, id는 그 주의 첫 날이고 미래 날짜 칸은 nil
struct CalendarHeatmapWeek: Identifiable, Equatable {
    let id: Date
    let days: [Date?]
}
