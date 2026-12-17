@testable import Danogotchi
import Testing

@MainActor
struct SpriteSheetLoaderTests {
    @Test("같은 시트를 다시 부르면 처음 읽은 이미지를 그대로 준다") func reusesLoadedSheet() throws {
        let name = PetType.sprout.sheetName(level: 0)
        let first = try #require(SpriteSheetLoader.sheet(named: name))

        // body가 다시 계산될 때마다 파일을 새로 읽으면 여기서 깨진다
        #expect(SpriteSheetLoader.sheet(named: name) === first)
    }

    @Test("번들에 없는 시트는 nil이다") func missingSheetIsNil() {
        #expect(SpriteSheetLoader.sheet(named: "없는시트") == nil)
    }
}
