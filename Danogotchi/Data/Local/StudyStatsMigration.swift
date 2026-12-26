import CoreData
import Domain

enum StudyStatsMigration {
    private static let backfillVersionKey = "com.maekie.Danogotchi.studyReportBackfillVersion"
    private static let backfillVersion = 1

    static func preflight(storeURL: URL, destinationModel: NSManagedObjectModel) throws {
        guard FileManager.default.fileExists(atPath: storeURL.path) else { return }
        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(
            ofType: NSSQLiteStoreType, at: storeURL, options: [NSReadOnlyPersistentStoreOption: true]
        )
        guard !destinationModel.isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata) else { return }
        guard let sourceModel = NSManagedObjectModel.mergedModel(
            from: [Bundle(for: LearningHistoryEntity.self)], forStoreMetadata: metadata
        ) else { throw StudyStatsDataError.invalidRecord }

        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: sourceModel)
        let store = try coordinator.addPersistentStore(
            ofType: NSSQLiteStoreType, configurationName: nil, at: storeURL,
            options: [NSReadOnlyPersistentStoreOption: true]
        )
        defer { try? coordinator.remove(store) }
        let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator
        let names = ["LearningHistoryEntity", "QuizSessionEntity"].filter { sourceModel.entitiesByName[$0] != nil }
        try context.performAndWait {
            for name in names {
                try validateIdentifiers(entityName: name, context: context)
            }
        }
        _ = try NSMappingModel.inferredMappingModel(forSourceModel: sourceModel, destinationModel: destinationModel)
    }

    static func validateIdentifiers(entityName: String, context: NSManagedObjectContext) throws {
        let request = NSFetchRequest<NSManagedObject>(entityName: entityName)
        let records = try context.fetch(request)
        var ids = Set<UUID>()
        for record in records {
            guard let id = record.value(forKey: "id") as? UUID, ids.insert(id).inserted else {
                throw StudyStatsDataError.invalidIdentifiers
            }
        }
    }

    static func backfillIfNeeded(context: NSManagedObjectContext) throws {
        try context.performAndWait {
            guard let coordinator = context.persistentStoreCoordinator,
                  let store = coordinator.persistentStores.first else {
                throw StudyStatsDataError.invalidRecord
            }
            let version = coordinator.metadata(for: store)[backfillVersionKey] as? Int ?? 0
            guard version < backfillVersion else { return }

            try backfill(context: context)
            let previousMetadata = coordinator.metadata(for: store)
            var metadata = previousMetadata
            metadata[backfillVersionKey] = backfillVersion
            coordinator.setMetadata(metadata, for: store)
            do {
                try context.save()
            } catch {
                context.rollback()
                coordinator.setMetadata(previousMetadata, for: store)
                throw error
            }
        }
    }

    static func backfill(context: NSManagedObjectContext) throws {
        try context.performAndWait {
            do {
                try validateIdentifiers(entityName: "LearningHistoryEntity", context: context)
                try validateIdentifiers(entityName: "QuizSessionEntity", context: context)
                let words = try context.fetch(VocabEntity.fetchRequest())
                var topicsByID: [UUID: String] = [:]
                for word in words {
                    if let id = word.id, let topic = topicIdentifier(word.bookType) {
                        topicsByID[id] = topic
                    }
                }
                for word in words where word.originalTopic == nil {
                    word.originalTopic = word.sourceWordId.flatMap { topicsByID[$0] }
                        ?? topicIdentifier(word.bookType)
                }
                let request = LearningHistoryEntity.fetchRequest()
                request.predicate = NSPredicate(format: "vocabId == nil")
                for history in try context.fetch(request) {
                    guard let word = history.vocab, let id = word.id,
                          let name = word.word, let meaning = word.meaning,
                          history.createAt != nil else {
                        throw StudyStatsDataError.invalidRecord
                    }
                    history.sourceWordIdSnapshot = word.sourceWordId
                    history.wordSnapshot = name
                    history.meaningSnapshot = meaning
                    history.topicSnapshot = topicIdentifier(word.originalTopic) ?? topicIdentifier(word.bookType)
                    history.partOfSpeechSnapshot = partIdentifier(word.partOfSpeech)
                    history.vocabId = id
                }
                try context.save()
            } catch {
                context.rollback()
                throw error
            }
        }
    }

    private static func topicIdentifier(_ value: String?) -> String? {
        switch value {
        case "travel", "Travel", "여행": "travel"
        case "business", "Business", "비즈니스": "business"
        case "emotion", "Emotion", "감정": "emotion"
        case "life", "Life", "daily", "일상": "life"
        default: nil
        }
    }

    private static func partIdentifier(_ value: String?) -> String? {
        switch value {
        case "noun", "Noun", "명사": "noun"
        case "verb", "Verb", "동사": "verb"
        case "adj", "Adj.", "adjective", "형용사": "adj"
        case "adv", "Adv.", "adverb", "부사": "adv"
        default: nil
        }
    }
}
