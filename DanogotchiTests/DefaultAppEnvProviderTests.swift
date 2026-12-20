@testable import Danogotchi
import Foundation
import Testing
import UIKit

struct DefaultAppEnvProviderTests {
    @Test func versionTextOmitsZeroPatch() {
        #expect(DefaultAppEnvProvider.versionText(.init(majorVersion: 27, minorVersion: 2, patchVersion: 0)) == "27.2")
        #expect(DefaultAppEnvProvider.versionText(.init(majorVersion: 27, minorVersion: 2, patchVersion: 1)) == "27.2.1")
    }

    @MainActor @Test func valuesDescribeRunningDevice() {
        let provider = DefaultAppEnvProvider(installationID: "ID")

        #expect(provider.systemVersion == UIDevice.current.systemVersion)
        #expect(provider.deviceModel.hasPrefix(UIDevice.current.model))
        #expect(provider.deviceModel.contains(","))
    }
}
