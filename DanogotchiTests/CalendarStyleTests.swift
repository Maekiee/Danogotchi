@testable import Danogotchi
import Foundation
import SwiftUI
import Testing

@MainActor
final class CalendarStyleTests {
    @Test func percentValueRoundsAndIsZeroWithoutAnswers() {
        #expect(CalendarStyle.percentValue(0, 0) == 0)
        #expect(CalendarStyle.percentValue(1, 3) == 33)
        #expect(CalendarStyle.percentValue(2, 3) == 67)
        #expect(CalendarStyle.percentValue(3, 3) == 100)
    }

    @Test func levelColorGetsDarkerPerLevelAndClampsOutOfRange() {
        let colors = (0...4).map(CalendarStyle.levelColor)
        #expect(Set(colors).count == 5)
        #expect(CalendarStyle.levelColor(-1) == colors[0])
        #expect(CalendarStyle.levelColor(9) == colors[4])
    }
}
