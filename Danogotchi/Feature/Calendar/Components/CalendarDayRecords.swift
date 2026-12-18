import ComposableArchitecture
import SwiftUI

/// 선택한 날의 학습 기록, 기록이 없으면 안내 문구
struct CalendarDayRecords: View {
    let store: StoreOf<CalendarFeature>
    let calendar: StudyCalendar
    let month: Date

    var body: some View {
        if calendar.days.isEmpty {
            CalendarStateCard(kind: .empty)
        } else if let date = store.selectedDate {
            if let day = calendar.days[date] {
                let accuracy = CalendarStyle.percentValue(day.correctCount, day.answerCount)
                CalendarHeading(
                    title: CalendarStyle.date(date, calendar: calendar.calendar, template: "MMMdE"),
                    subtitle: String(localized: "단어 \(day.words.count)개 · 정답률 \(accuracy)% · 퀴즈 \(day.quizCount)회")
                )
                ForEach(day.words) { word in
                    Button { store.send(.wordTapped(word.id)) } label: { CalendarWordCard(word: word) }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .combine)
                }
            } else {
                CalendarSelection(text: date == calendar.today
                    ? String(localized: "오늘은 아직 학습 기록이 없어요")
                    : String(localized: "이날은 학습 기록이 없어요"))
            }
        } else if !calendar.hasRecords(inMonth: month) {
            CalendarSelection(text: String(localized: "이 달에는 학습 기록이 없어요"))
        }
    }
}
