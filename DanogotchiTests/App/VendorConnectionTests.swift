@testable import Danogotchi
import Testing

@Suite(.tags(.integration))
struct VendorConnectionTests {
    @Test func crashlyticsIsConnectedAtLaunch() {
        #expect(CrashReporter.sender is CrashlyticsSender)
    }
}
