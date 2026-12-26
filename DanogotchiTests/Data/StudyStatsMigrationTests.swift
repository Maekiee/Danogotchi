import CoreData
@testable import Danogotchi
@testable import Domain
import Testing

@Suite(.tags(.integration))
@MainActor
final class StudyStatsMigrationTests {
    private let backfillVersionKey = "com.maekie.Danogotchi.studyReportBackfillVersion"

    @Test func sqliteMigrationBackfillsSnapshotsAndKeepsLegacyIndicesNil() async throws {
        try await withStoreURL { url in
            let oldModel = try legacyModel()
            let original = try open(url, model: oldModel)
            let wordID = UUID()
            let copyID = UUID()
            let historyID = UUID()
            let date = statsDate(2026, 8, 20)
            _ = insertWord(in: original.viewContext, id: wordID, topic: "travel")
            let copy = insertWord(in: original.viewContext, id: copyID, topic: "myBook")
            copy.setValue(wordID, forKey: "sourceWordId")
            let history = NSEntityDescription.insertNewObject(forEntityName: "LearningHistoryEntity", into: original.viewContext)
            history.setValue(historyID, forKey: "id")
            history.setValue(false, forKey: "isCorrect")
            history.setValue(date, forKey: "createAt")
            history.setValue(copy, forKey: "vocab")
            try original.viewContext.save()
            try close(original)

            try StudyStatsMigration.preflight(storeURL: url, destinationModel: testModel)
            let migrated = try open(url)
            try StudyStatsMigration.backfillIfNeeded(context: migrated.viewContext)
            let repository = DefaultLearningHistoryRepository(context: migrated.viewContext)
            let rows = try await repository.fetchAllHistory()
            let row = try #require(rows.first)
            #expect(rows.count == 1)
            #expect(row.id == historyID)
            #expect(row.vocabId == copyID)
            #expect(row.sourceWordIdSnapshot == wordID)
            #expect(row.wordSnapshot == "journey")
            #expect(row.meaningSnapshot == "여행")
            #expect(row.topicSnapshot == "travel")
            #expect(row.partOfSpeechSnapshot == "noun")
            #expect(row.createAt == date)
            #expect(!row.isCorrect)
            #expect(row.sessionId == nil)
            #expect(row.questionIndex == nil)
            #expect(try (DefaultVocabRepository(context: migrated.viewContext).readVocab(id: copyID)?.originalTopic) == "travel")

            try DefaultVocabRepository(context: migrated.viewContext)
                .updateVocab(id: copyID, word: "changed", meaning: "새 뜻", partOfSpeech: .verb)
            try StudyStatsMigration.backfill(context: migrated.viewContext)
            #expect(try await (repository.fetchAllHistory()) == rows)
            try DefaultVocabRepository(context: migrated.viewContext).deleteVocab(id: copyID)
            try close(migrated)

            let reopened = try open(url)
            defer { try? close(reopened) }
            #expect(try (backfillVersion(in: reopened.viewContext)) == 1)
            reopened.viewContext.retainsRegisteredObjects = true
            try StudyStatsMigration.backfillIfNeeded(context: reopened.viewContext)
            #expect(reopened.viewContext.registeredObjects.isEmpty)
            #expect(try await (DefaultLearningHistoryRepository(context: reopened.viewContext).fetchAllHistory()) == rows)
        }
    }

    @Test func emptyStorePersistsBackfillCompletion() async throws {
        try await withStoreURL { url in
            let container = try open(url)
            #expect(!container.viewContext.hasChanges)
            try StudyStatsMigration.backfillIfNeeded(context: container.viewContext)
            try close(container)

            let reopened = try open(url)
            defer { try? close(reopened) }
            #expect(try (backfillVersion(in: reopened.viewContext)) == 1)
        }
    }

    @Test func failedBackfillDoesNotMarkCompleteAndCanRetry() async throws {
        try await withStoreURL { url in
            let container = try open(url)
            defer { try? close(container) }
            let context = FailingSaveContext(concurrencyType: .mainQueueConcurrencyType)
            context.persistentStoreCoordinator = container.persistentStoreCoordinator
            defer { context.reset() }
            let history = try insertUnbackfilledHistory(in: context)

            context.failsSave = true
            #expect(throws: Error.self) { try StudyStatsMigration.backfillIfNeeded(context: context) }
            #expect(try (backfillVersion(in: context)) == nil)
            #expect(history.vocabId == nil)
            #expect(!context.hasChanges)

            context.failsSave = false
            try StudyStatsMigration.backfillIfNeeded(context: context)
            #expect(history.wordSnapshot == "journey")
            #expect(history.vocabId != nil)
            #expect(try (backfillVersion(in: context)) == 1)
        }
    }

    @Test func failedCompletionSaveRestoresMetadataAndCanRetry() async throws {
        try await withStoreURL { url in
            let container = try open(url)
            let coordinator = container.persistentStoreCoordinator
            let store = try #require(coordinator.persistentStores.first)
            let context = FailingSaveContext(concurrencyType: .mainQueueConcurrencyType)
            context.persistentStoreCoordinator = coordinator
            var metadata = coordinator.metadata(for: store)
            metadata[backfillVersionKey] = 0
            metadata["testMetadata"] = "preserved"
            coordinator.setMetadata(metadata, for: store)
            try context.save()

            context.failsSave = true
            #expect(throws: Error.self) { try StudyStatsMigration.backfillIfNeeded(context: context) }
            #expect(try (backfillVersion(in: context)) == 0)
            let persisted = try NSPersistentStoreCoordinator.metadataForPersistentStore(ofType: NSSQLiteStoreType, at: url)
            #expect(persisted[backfillVersionKey] as? Int == 0)

            context.failsSave = false
            try StudyStatsMigration.backfillIfNeeded(context: context)
            #expect(try (backfillVersion(in: context)) == 1)
            context.reset()
            try close(container)

            let reopened = try open(url)
            defer { try? close(reopened) }
            #expect(try (backfillVersion(in: reopened.viewContext)) == 1)
            let reopenedStore = try #require(reopened.persistentStoreCoordinator.persistentStores.first)
            #expect(reopened.persistentStoreCoordinator.metadata(for: reopenedStore)["testMetadata"] as? String == "preserved")
        }
    }

    @Test func backfilledStoreWithoutCompletionKeepsSnapshotsAfterReopen() async throws {
        try await withStoreURL { url in
            let container = try open(url)
            let history = try insertUnbackfilledHistory(in: container.viewContext)
            try StudyStatsMigration.backfill(context: container.viewContext)
            let original = try history.toDomain()
            #expect(try (backfillVersion(in: container.viewContext)) == nil)
            history.vocab?.word = "changed"
            history.vocab?.meaning = "새 뜻"
            try container.viewContext.save()
            try close(container)

            let reopened = try open(url)
            defer { try? close(reopened) }
            try StudyStatsMigration.backfillIfNeeded(context: reopened.viewContext)
            #expect(try await (DefaultLearningHistoryRepository(context: reopened.viewContext).fetchAllHistory()) == [original])
            #expect(try (backfillVersion(in: reopened.viewContext)) == 1)
        }
    }

    @Test func duplicateLegacyIDsStopBeforeSQLiteMigrationWithoutDeletingRows() async throws {
        try await withStoreURL { url in
            let sourceModel = try legacyModel()
            let old = try open(url, model: sourceModel)
            let word = insertWord(in: old.viewContext, id: UUID(), topic: "life")
            let duplicateID = UUID()
            for _ in 0..<2 {
                let history = NSEntityDescription.insertNewObject(forEntityName: "LearningHistoryEntity", into: old.viewContext)
                history.setValue(duplicateID, forKey: "id")
                history.setValue(Date(), forKey: "createAt")
                history.setValue(true, forKey: "isCorrect")
                history.setValue(word, forKey: "vocab")
            }
            try old.viewContext.save()
            try close(old)
            if let error = #expect(throws: (any Error).self, performing: { try StudyStatsMigration.preflight(
                storeURL: url, destinationModel: testModel
            ) }) { #expect(error as? StudyStatsDataError == .invalidIdentifiers) }
            let reopened = try open(url, model: sourceModel)
            defer { try? close(reopened) }
            let request = NSFetchRequest<NSFetchRequestResult>(entityName: "LearningHistoryEntity")
            #expect(try (reopened.viewContext.count(for: request)) == 2)
        }
    }

    @Test func nilIdentifierAndMissingSnapshotSourceFailWithoutPartialBackfill() throws {
        let context = makeInMemoryContext()
        let history = LearningHistoryEntity(context: context)
        history.createAt = Date()
        history.isCorrect = true
        if let error = #expect(
            throws: (any Error).self,
            performing: { try StudyStatsMigration.validateIdentifiers(entityName: "LearningHistoryEntity", context: context) }
        ) {
            #expect(error as? StudyStatsDataError == .invalidIdentifiers)
        }
        history.id = UUID()
        try context.save()
        #expect(throws: Error.self) { try StudyStatsMigration.backfill(context: context) }
        #expect(!context.hasChanges)
        #expect(try (context.count(for: LearningHistoryEntity.fetchRequest())) == 1)
        #expect(try (context.fetch(LearningHistoryEntity.fetchRequest()).first?.vocabId) == nil)
    }

    @Test func sqliteConstraintsRejectDuplicateAnswerAndSessionAndAllowRetryAfterRollback() async throws {
        try await withStoreURL { url in
            let container = try open(url)
            defer { try? close(container) }
            let context = container.viewContext
            context.mergePolicy = NSMergePolicy.error
            let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
            let repository = DefaultLearningHistoryRepository(context: context)
            let answer = makeQuizAnswer(word)
            try repository.addHistory(answer)
            let duplicateAnswer = LearningHistoryEntity(context: context)
            duplicateAnswer.id = answer.history.id
            duplicateAnswer.createAt = Date()
            duplicateAnswer.isCorrect = false
            #expect(throws: Error.self) { try context.saveOrRollback() }
            #expect(!context.hasChanges)
            #expect(try await (repository.fetchAllHistory()) == [answer.history])

            let duplicateSession = QuizSessionEntity(context: context)
            duplicateSession.id = answer.session.id
            duplicateSession.startedAt = answer.session.startedAt
            duplicateSession.questionCount = 1
            #expect(throws: Error.self) { try context.saveOrRollback() }
            #expect(!context.hasChanges)
            try repository.addHistory(answer)
            #expect(try (context.count(for: QuizSessionEntity.fetchRequest())) == 1)
            #expect(try await (repository.fetchAllHistory()) == [answer.history])
        }
    }

    @Test func backgroundReadReturnsIndependentValuesAfterDeletedWordAndSession() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let container = try open(directory.appendingPathComponent("report.sqlite"))
        defer { try? close(container) }
        let context = container.viewContext
        let word = try DefaultVocabRepository(context: context).createVocab(vocab: "apple", meaning: "사과")
        let repository = DefaultLearningHistoryRepository(context: context)
        try repository.addHistory(makeQuizAnswer(word))
        let first = try await repository.fetchStatsRecords()
        #expect(first.histories.count == 1)
        #expect(first.sessions.count == 1)
        try DefaultVocabRepository(context: context).deleteVocab(id: word.id)
        try context.delete(#require(context.fetch(QuizSessionEntity.fetchRequest()).first))
        try context.saveOrRollback()
        let second = try await repository.fetchStatsRecords()
        #expect(second.histories.first?.wordSnapshot == "apple")
        #expect(second.histories.first?.sessionId == nil)
        #expect(second.sessions.isEmpty)
        #expect(first.histories.first?.sessionId != nil)
    }

    private func legacyModel() throws -> NSManagedObjectModel {
        let bundle = Bundle(for: LearningHistoryEntity.self)
        let directory = try #require(bundle.url(forResource: "Model", withExtension: "momd"))
        return try #require(NSManagedObjectModel(contentsOf: directory.appendingPathComponent("Model.mom")))
    }

    private func backfillVersion(in context: NSManagedObjectContext) throws -> Int? {
        let coordinator = try #require(context.persistentStoreCoordinator)
        let store = try #require(coordinator.persistentStores.first)
        return coordinator.metadata(for: store)[backfillVersionKey] as? Int
    }

    private func insertUnbackfilledHistory(in context: NSManagedObjectContext) throws -> LearningHistoryEntity {
        let word = insertWord(in: context, id: UUID(), topic: "travel")
        let history = LearningHistoryEntity(context: context)
        history.id = UUID()
        history.createAt = statsDate()
        history.isCorrect = true
        history.setValue(word, forKey: "vocab")
        try context.save()
        return history
    }

    private func insertWord(in context: NSManagedObjectContext, id: UUID, topic: String) -> NSManagedObject {
        let word = NSEntityDescription.insertNewObject(forEntityName: "VocabEntity", into: context)
        word.setValue(id, forKey: "id")
        word.setValue("journey", forKey: "word")
        word.setValue("여행", forKey: "meaning")
        word.setValue(topic, forKey: "bookType")
        word.setValue("noun", forKey: "partOfSpeech")
        word.setValue(Date(), forKey: "createAt")
        return word
    }

    private func open(_ url: URL, model: NSManagedObjectModel = testModel) throws -> NSPersistentContainer {
        let container = NSPersistentContainer(name: "Model", managedObjectModel: model)
        let description = NSPersistentStoreDescription(url: url)
        description.shouldAddStoreAsynchronously = false
        container.persistentStoreDescriptions = [description]
        var loadError: Error?
        container.loadPersistentStores { _, error in loadError = error }
        if let loadError { throw loadError }
        return container
    }

    private func close(_ container: NSPersistentContainer) throws {
        container.viewContext.reset()
        for store in container.persistentStoreCoordinator.persistentStores {
            try container.persistentStoreCoordinator.remove(store)
        }
    }

    private func withStoreURL(_ body: (URL) async throws -> Void) async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try await body(directory.appendingPathComponent("report.sqlite"))
    }
}
