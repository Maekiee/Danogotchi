@testable import Danogotchi
@testable import Domain
import Foundation
import Testing

final class CrashContextTests {
    @Test func vocabCountBucketBoundaries() {
        let cases: [(Int, String)] = [
            (0, "0"), (1, "1-50"), (50, "1-50"), (51, "51-200"), (200, "51-200"), (201, "201+")
        ]
        for (count, bucket) in cases {
            #expect(CrashContext.vocabCountBucket(count) == bucket, "\(count)")
        }
    }

    @Test func petStageIsLevelNoneOrDead() {
        #expect(CrashContext.petStage(nil, now: testBase) == "none")
        #expect(CrashContext.petStage(makePet(level: 3), now: testBase) == "3")
        #expect(CrashContext.petStage(makePet(level: 7), now: testBase) == "7")
        #expect(CrashContext.petStage(makePet(level: 3, hp: 0), now: testBase) == "dead")
    }

    /// 저장된 HP가 남아 있어도 지금 기준으로 정산하면 죽은 펫은 dead다
    @Test func petStageSettlesElapsedTimeWithoutSaving() {
        let neglected = makePet(level: 2, satiety: 0, hydration: 0, fun: 0, cleanliness: 0, hp: 1,
                                stateUpdatedAt: hoursAgo(1000))

        #expect(CrashContext.petStage(neglected, now: testBase) == "dead")
        #expect(neglected.state.hp == 1, "값 타입이라 원본은 바뀌지 않는다")
    }
}
