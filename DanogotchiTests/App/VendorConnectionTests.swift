@testable import Danogotchi
import Testing
@testable import Util

@Suite(.tags(.integration))
struct VendorConnectionTests {
    @Test func crashlyticsIsConnectedAtLaunch() {
        #expect(CrashReporter.sender is CrashlyticsSender)
    }
}
