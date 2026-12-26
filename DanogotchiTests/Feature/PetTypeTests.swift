@testable import DesignSystem
@testable import Domain
import Testing

@MainActor
final class PetTypeTests {
    @Test("시트 이름은 모든 레벨에서 번들의 실제 이미지로 로드된다") func sheetNamesLoadBundledImagesAtEveryLevel() {
        for type in PetType.allCases {
            for level in 0...Pet.maxLevel {
                let name = type.sheetName(level: level)
                #expect(SpriteSheetLoader.sheet(named: name) != nil, "\(name) 로드 실패")
            }
        }
    }

    @Test("범위를 벗어난 레벨은 정책 상한으로 잘린다") func outOfRangeLevelIsClampedToPolicyCap() {
        for type in PetType.allCases {
            #expect(type.sheetName(level: -1) == type.sheetName(level: 0))
            #expect(
                type.sheetName(level: Pet.maxLevel + 1) ==
                    type.sheetName(level: Pet.maxLevel)
            )
        }
    }
}
