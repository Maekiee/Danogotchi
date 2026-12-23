import Foundation

@MainActor
protocol PrepareDatabaseUseCase: Sendable {
    /// 저장소 로드·마이그레이션·초기 시드, 재시도 가능
    func execute() throws
}

struct DefaultPrepareDatabaseUseCase: PrepareDatabaseUseCase {
    let databasePreparer: DatabasePreparing

    func execute() throws {
        try databasePreparer.prepareIfNeeded()
    }
}
