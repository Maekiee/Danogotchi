import CoreData

final class DefaultLearningHistoryRepository: LearningHistoryRepository {
    private let context: NSManagedObjectContext
    /// 전체 기록 조회 전용 백그라운드 context
    private let readContext: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
        readContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        readContext.persistentStoreCoordinator = context.persistentStoreCoordinator
    }

    func addHistory(_ answer: QuizAnswer) throws {
        try context.performAndWait {
            let previousPolicy = context.mergePolicy
            context.mergePolicy = NSMergePolicy.error
            defer { context.mergePolicy = previousPolicy }
            do {
                let value = answer.history
                guard answer.session.questionCount > 0,
                      let index = value.questionIndex,
                      (0..<answer.session.questionCount).contains(index),
                      value.sessionId == answer.session.id else {
                    throw StudyStatsDataError.invalidRecord
                }
                let sessionRequest = QuizSessionEntity.fetchRequest()
                sessionRequest.predicate = NSPredicate(format: "id == %@", answer.session.id as CVarArg)
                let sessions = try context.fetch(sessionRequest)
                guard sessions.count <= 1 else { throw StudyStatsDataError.invalidIdentifiers }
                if let session = sessions.first, try session.toDomain() != answer.session {
                    throw StudyStatsDataError.conflictingSession
                }

                let request = LearningHistoryEntity.fetchRequest()
                request.predicate = NSPredicate(
                    format: "id == %@ OR (session.id == %@ AND questionIndex == %lld)",
                    value.id as CVarArg, answer.session.id as CVarArg, Int64(index)
                )
                let matches = try context.fetch(request)
                if !matches.isEmpty {
                    guard matches.count == 1, try matches[0].toDomain() == value else {
                        throw StudyStatsDataError.conflictingAnswer
                    }
                    return
                }

                let wordRequest = VocabEntity.fetchRequest()
                wordRequest.predicate = NSPredicate(format: "id == %@", value.vocabId as CVarArg)
                wordRequest.fetchLimit = 1
                guard let word = try context.fetch(wordRequest).first else {
                    throw PersistenceError.entityNotFound
                }
                let session = sessions.first ?? QuizSessionEntity(context: context)
                session.id = answer.session.id
                session.startedAt = answer.session.startedAt
                session.questionCount = Int64(answer.session.questionCount)

                let history = LearningHistoryEntity(context: context)
                history.id = value.id
                history.vocabId = value.vocabId
                history.vocab = word
                history.isCorrect = value.isCorrect
                history.createAt = value.createAt
                history.sourceWordIdSnapshot = value.sourceWordIdSnapshot
                history.wordSnapshot = value.wordSnapshot
                history.meaningSnapshot = value.meaningSnapshot
                history.topicSnapshot = value.topicSnapshot
                history.partOfSpeechSnapshot = value.partOfSpeechSnapshot
                history.questionIndex = NSNumber(value: index)
                history.session = session
                try context.saveOrRollback()
            } catch {
                context.rollback()
                throw error
            }
        }
    }

    func fetchAllHistory() async throws -> [LearningHistory] {
        try await readLatest { context in
            try context.fetch(Self.historyRequest()).map { try $0.toDomain() }
        }
    }

    func fetchLatestHistory() throws -> LearningHistory? {
        try context.performAndWait {
            let request = LearningHistoryEntity.fetchRequest()
            request.sortDescriptors = [NSSortDescriptor(key: "createAt", ascending: false)]
            request.fetchLimit = 1
            return try context.fetch(request).first?.toDomain()
        }
    }

    func fetchHistory(vocabId: UUID) throws -> [LearningHistory] {
        try context.performAndWait {
            let request = Self.historyRequest()
            request.predicate = NSPredicate(format: "vocabId == %@", vocabId as CVarArg)
            return try context.fetch(request).map { try $0.toDomain() }
        }
    }

    func accuracy(vocabId: UUID) throws -> Double? {
        let histories = try fetchHistory(vocabId: vocabId)
        guard !histories.isEmpty else { return nil }
        return Double(histories.filter(\.isCorrect).count) / Double(histories.count)
    }

    func fetchStatsRecords() async throws -> StudyStatsRecords {
        try await readLatest { context in
            try Task.checkCancellation()
            // 기록과 회차를 같은 시점으로 읽기
            try context.setQueryGenerationFrom(.current)
            let histories = try context.fetch(Self.historyRequest()).map { try $0.toDomain() }
            let sessions = try context.fetch(QuizSessionEntity.fetchRequest()).map { try $0.toDomain() }
            return StudyStatsRecords(histories: histories, sessions: sessions)
        }
    }

    /// 읽을 때마다 context를 비워 다음 조회가 직전 저장까지 보게 함
    private func readLatest<Value: Sendable>(
        _ read: @escaping @Sendable (NSManagedObjectContext) throws -> Value
    ) async throws -> Value {
        let context = readContext
        return try await context.perform {
            // 고정한 시점을 계속 붙잡으면 SQLite WAL이 비워지지 않음
            defer { context.reset() }
            return try read(context)
        }
    }

    private static func historyRequest() -> NSFetchRequest<LearningHistoryEntity> {
        let request = LearningHistoryEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "createAt", ascending: true)]
        return request
    }
}
