import CoreData

/// Core Data 모델, 두 번 불러오면 엔티티 클래스가 겹치므로 하나를 함께 씀
public enum StoreModel {
    static let bundle = Bundle.module

    @MainActor public static let model: NSManagedObjectModel = {
        guard let url = bundle.url(forResource: "Model", withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: url) else {
            preconditionFailure("번들에 Core Data 모델이 없음")
        }
        return model
    }()
}
