import Combine
@testable import Danogotchi
import Testing
import UIKit

final class ControlledSavePhotoThemeUseCase: SavePhotoThemeUseCase {
    private(set) var datas: [Data] = []
    private(set) var crops: [CGRect] = []
    private var pending: PassthroughSubject<Void, Error>?

    func execute(imageData: Data, crop: PhotoThemeCrop) async throws {
        datas.append(imageData)
        crops.append(crop.rect)
        #expect(pending == nil, "A pending save must not be replaced by another confirm")
        let subject = PassthroughSubject<Void, Error>()
        pending = subject
        for try await _ in subject.values { return }
    }

    func complete(_ result: Result<Void, Error>) {
        guard let subject = pending else {
            Issue.record("No pending save")
            return
        }
        pending = nil

        switch result {
        case .success:
            subject.send(())
            subject.send(completion: .finished)
        case let .failure(error):
            subject.send(completion: .failure(error))
        }
    }
}

/// 단색 8×8 PNG — 사진첩에서 받은 바이트와 디코딩된 미리보기 한 쌍
func solidImage(color: UIColor, sourceLocation: SourceLocation = #_sourceLocation) throws -> (data: Data, image: CGImage) {
    let data = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).pngData { context in
        color.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
    }
    return try (data, #require(UIImage(data: data)?.cgImage, sourceLocation: sourceLocation))
}
