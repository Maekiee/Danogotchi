/// 사용 기록을 보내는 외부 SDK
@MainActor
public protocol AnalyticsSending {
    func track(name: String, properties: [String: Any])
    func screenViewed(_ name: String)
}
