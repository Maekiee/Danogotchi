@testable import Danogotchi
import Testing

struct VendorConnectionTests {
    @Test func crashlyticsIsConnectedAtLaunch() {
        #expect(CrashReporter.sender is CrashlyticsSender)
    }
}
