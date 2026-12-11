@testable import Danogotchi
import Foundation
import SwiftUI
import Testing

final class CalendarStyleTests {
    @Test func percentValueRoundsAndIsZeroWithoutAnswers() {
        #expect(CalendarStyle.percentValue(0, 0) == 0)
        #expect(CalendarStyle.percentValue(1, 3) == 33)
        #expect(CalendarStyle.percentValue(2, 3) == 67)
        #expect(CalendarStyle.percentValue(3, 3) == 100)
    }

    @Test func partTitleNamesEachPartOfSpeechAndFallsBackToUnknown() {
        let expected = ["noun": "명사", "verb": "동사", "adj": "형용사", "adv": "부사"]
        for (id, title) in expected {
            #expect(CalendarStyle.partTitle(id) == String(localized: String.LocalizationValue(title)), Comment(rawValue: id))
        }
        for id in ["unknown", "", nil] {
            #expect(CalendarStyle.partTitle(id) == String(localized: "미분류"), Comment(rawValue: String(describing: id)))
        }
    }

    @Test func levelColorGetsDarkerPerLevelAndClampsOutOfRange() {
        let colors = (0...4).map(CalendarStyle.levelColor)
        #expect(Set(colors).count == 5)
        #expect(CalendarStyle.levelColor(-1) == colors[0])
        #expect(CalendarStyle.levelColor(9) == colors[4])
    }
}
