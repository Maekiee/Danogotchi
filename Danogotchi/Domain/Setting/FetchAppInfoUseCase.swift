import Foundation

public protocol FetchAppInfoUseCase: Sendable {
    /// 앱 버전과 기기 정보 조회
    func execute() -> AppInfo
}

public struct DefaultFetchAppInfoUseCase: FetchAppInfoUseCase {
    let appEnv: AppEnvProvider

    public init(appEnv: AppEnvProvider) {
        self.appEnv = appEnv
    }

    public func execute() -> AppInfo {
        appEnv.appInfo
    }
}
