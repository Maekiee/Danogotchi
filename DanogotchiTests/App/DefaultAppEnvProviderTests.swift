@testable import Danogotchi
@testable import Domain
import Foundation
import Testing
import UIKit

struct DefaultAppEnvProviderTests {
    @Test func versionTextOmitsZeroPatch() {
        #expect(DefaultAppEnvProvider.versionText(.init(majorVersion: 27, minorVersion: 2, patchVersion: 0)) == "27.2")
        #expect(DefaultAppEnvProvider.versionText(.init(majorVersion: 27, minorVersion: 2, patchVersion: 1)) == "27.2.1")
    }

    @MainActor @Test func valuesDescribeRunningDevice() {
        let info = DefaultAppEnvProvider(installationID: "ID").appInfo

        #expect(info.installationID == "ID")
        #expect(info.appVersion?.isEmpty == false)
        #expect(info.systemVersion == UIDevice.current.systemVersion)
        #expect(info.deviceModel.hasPrefix(UIDevice.current.model))
        #expect(info.deviceModel.contains(","))
    }
}
