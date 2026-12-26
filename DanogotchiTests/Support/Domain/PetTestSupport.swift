@testable import Danogotchi
import Foundation

let testBase = Date(timeIntervalSince1970: 1_700_000_000)

func hoursLater(_ hours: Double) -> Date {
    testBase.addingTimeInterval(hours * 3600)
}

/// 유스케이스에 `now: { testBase }`를 넘기고 그 이전 시각으로 경과를 심는다.
func hoursAgo(_ hours: Double) -> Date {
    testBase.addingTimeInterval(-hours * 3600)
}

func makeState(
    satiety: Double = 100,
    hydration: Double = 100,
    fun: Double = 100,
    cleanliness: Double = 100,
    hp: Double = PetState.maxHP,
    updatedAt: Date = testBase
) -> PetState {
    PetState(
        satiety: satiety,
        hydration: hydration,
        fun: fun,
        cleanliness: cleanliness,
        hp: hp,
        updatedAt: updatedAt
    )
}

func makePet(
    name: String = "테스트",
    level: Int = 0,
    experience: Int = 0,
    satiety: Double = 100,
    hydration: Double = 100,
    fun: Double = 100,
    cleanliness: Double = 100,
    hp: Double = PetState.maxHP,
    stateUpdatedAt: Date = testBase
) -> Pet {
    Pet(
        id: UUID(),
        type: .sprout,
        name: name,
        level: level,
        experience: experience,
        state: makeState(
            satiety: satiety,
            hydration: hydration,
            fun: fun,
            cleanliness: cleanliness,
            hp: hp,
            updatedAt: stateUpdatedAt
        ),
        createAt: testBase
    )
}

/// 결과 종류와 무관하게 정산된 상태를 꺼낸다 — 어느 결과든 저장 대상이다.
func stateAfterCare(_ state: PetState, _ stat: PetCareStat, _ now: Date) -> PetState {
    switch state.cared(stat, now: now) {
    case let .success(updated), let .alreadyFull(updated), let .dead(updated):
        updated
    }
}
