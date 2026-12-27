@testable import FeatureStudyStats
import Foundation
import SwiftUI
import Testing

@MainActor
final class CalendarStyleTests {
    @Test func levelColorGetsDarkerPerLevelAndClampsOutOfRange() {
        let colors = (0...4).map(CalendarStyle.levelColor)
        #expect(Set(colors).count == 5)
        #expect(CalendarStyle.levelColor(-1) == colors[0])
        #expect(CalendarStyle.levelColor(9) == colors[4])
    }
}
