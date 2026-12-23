import Foundation

protocol FetchAppInfoUseCase: Sendable {
    /// 앱 버전과 기기 정보 조회
    func execute() -> AppInfo
}

struct DefaultFetchAppInfoUseCase: FetchAppInfoUseCase {
    let appEnv: AppEnvProvider

    func execute() -> AppInfo {
        appEnv.appInfo
    }
}
