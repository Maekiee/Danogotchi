import Testing
@testable import Util
@testable import Vendor

@Suite(.tags(.integration))
struct VendorConnectionTests {
    @Test func crashlyticsIsConnectedAtLaunch() {
        #expect(CrashReporter.sender is CrashlyticsSender)
    }
}
