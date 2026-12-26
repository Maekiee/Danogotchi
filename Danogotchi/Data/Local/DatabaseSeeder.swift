import CoreData
import Domain
import Foundation

/// 최초 실행 시 나의 단어장 생성
enum DatabaseSeeder {
    static func seedIfNeeded(context: NSManagedObjectContext) throws {
        let request = VocabBookEntity.fetchRequest()
        guard try context.count(for: request) == 0 else { return }

        let book = VocabBookEntity(context: context)
        book.id = UUID()
        book.title = BookTopic.myBook.title
        book.bookType = BookTopic.myBook.rawValue
        book.createAt = Date()

        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
