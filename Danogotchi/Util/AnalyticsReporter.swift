import Foundation

/// 사용 기록 전송 진입점, 연결 전 호출은 무시
@MainActor
public enum AnalyticsReporter {
    private static var sender: AnalyticsSending?

    public static func connect(_ sender: AnalyticsSending) {
        self.sender = sender
    }

    public static func track(name: String, properties: [String: Any]) {
        sender?.track(name: name, properties: properties)
    }

    static func screenViewed(_ name: String) {
        sender?.screenViewed(name)
    }

    /// 단위 테스트 호스트·UI 테스트 실행이면 전송하지 않음
    public nonisolated static func isTestRun(environment: [String: String], arguments: [String]) -> Bool {
        environment["XCTestConfigurationFilePath"] != nil
            || arguments.contains { $0.hasPrefix("-uiTesting") }
            || environment.keys.contains { $0.hasSuffix("_UI_TEST") }
    }
}
