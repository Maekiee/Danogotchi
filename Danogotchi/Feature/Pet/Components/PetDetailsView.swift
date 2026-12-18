import ComposableArchitecture
import SwiftUI

/// 이름·상태·돌봄 수치와 돌봄 버튼, 펫을 읽기 전에는 비어 있음
struct PetDetailsView: View {
    let store: StoreOf<PetFeature>
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if let info = store.info {
            let pet = info.pet
            VStack(spacing: AppSpacing.space20) {
                Text(pet.name)
                    .font(AppFont.title1)
                    .foregroundStyle(AppColor.textPrimary)
                    .centeredLinesWhenEnlarged()
                    .accessibilityIdentifier("pet.name")

                PetConditionView(
                    hearts: info.hearts,
                    hp: pet.state.hp,
                    moodTitle: pet.isDead ? String(localized: "세상을 떠났어요") : info.mood.title
                )

                PetExperienceView(level: pet.level, progress: info.progress, isMaxLevel: info.isMaxLevel)

                VStack(spacing: AppSpacing.space12) {
                    ForEach(PetCareStat.allCases, id: \.self) { stat in
                        CareStatRowView(stat: stat, value: pet.state[keyPath: stat.keyPath])
                    }
                }

                PetDangerNotice(state: pet.state)

                LazyVGrid(
                    columns: Array(
                        repeating: GridItem(.flexible(), spacing: AppSpacing.space12),
                        count: dynamicTypeSize.isAccessibilitySize ? 1 : 2
                    ),
                    spacing: AppSpacing.space12
                ) {
                    ForEach(PetCareStat.allCases, id: \.self) { stat in
                        PrimaryFillButton(title: stat.actionTitle) { store.send(.careTapped(stat)) }
                            .disabled(pet.isDead || pet.state[keyPath: stat.keyPath] >= PetState.careThreshold)
                            .accessibilityIdentifier("pet.care.\(stat.rawValue)")
                    }
                }

                if !info.isMaxLevel {
                    PrimaryFillButton(title: String(localized: "레벨업")) { store.send(.levelUpTapped) }
                        .disabled(!info.canLevelUp || pet.isDead)
                        .accessibilityIdentifier("pet.levelUp")
                }
                if pet.isDead {
                    PrimaryFillButton(title: String(localized: "부활")) { store.send(.reviveTapped) }
                        .accessibilityIdentifier("pet.revive")
                }

                #if DEBUG
                    Color.clear
                        .containerRelativeFrame(.vertical) { height, _ in height * 0.3 }
                    HStack(spacing: AppSpacing.space12) {
                        PrimaryFillButton(title: "Lv -1") { store.send(.levelDeltaTapped(-1)) }
                            .accessibilityIdentifier("pet.levelMinus")
                        PrimaryFillButton(title: "Lv +1") { store.send(.levelDeltaTapped(1)) }
                            .accessibilityIdentifier("pet.levelPlus")
                    }
                #endif
            }
            .padding(.horizontal, AppSpacing.space20)
        }
    }
}
