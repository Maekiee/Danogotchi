import Foundation

@MainActor
public protocol DatabasePreparing: Sendable {
    /// 저장소 로드·마이그레이션·초기 시드, 재시도 가능
    func prepareIfNeeded() throws
}
