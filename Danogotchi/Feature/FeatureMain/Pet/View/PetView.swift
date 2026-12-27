import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI
#if DEBUG
    import DomainTesting
#endif

struct PetView: View {
    @Bindable var store: StoreOf<PetFeature>
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.space20) {
                    Color.clear
                        .accessibilityIdentifier(store.weatherType.map { "pet.weather.\($0.rawValue)" } ?? "")
                        .aspectRatio(3.0 / 2.0, contentMode: .fit)
                        .background {
                            WeatherSpriteView(type: store.weatherType ?? .clear)
                        }
                        .overlay(alignment: .bottom) {
                            if let info = store.info {
                                PetSpriteView(
                                    sheetName: info.pet.type.sheetName(level: info.pet.level),
                                    clip: PetSpriteClip(mood: info.mood, isDead: info.pet.isDead)
                                )
                                .frame(width: 160, height: 160)
                                .padding(.bottom, AppSpacing.space20)
                            }
                        }

                    if let info = store.info {
                        let pet = info.pet
                        VStack(spacing: AppSpacing.space20) {
                            Text(pet.name)
                                .font(AppFont.title1)
                                .foregroundStyle(AppColor.textPrimary)
                                .centeredLinesWhenEnlarged()
                                .accessibilityIdentifier("pet.name")

                            let heartBar = HeartBarView(hearts: info.hearts)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("체력")
                                .accessibilityValue(String(localized: "\(Int(PetState.maxHP)) 중 \(Int(pet.state.hp))"))
                            let mood = Text(store.moodTitle ?? "")
                                .font(AppFont.headline)
                                .foregroundStyle(AppColor.textSecondary)
                                .accessibilityIdentifier("pet.mood")
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: AppSpacing.space12) {
                                    heartBar
                                    Spacer(minLength: 0)
                                    mood
                                }
                                if dynamicTypeSize > .large {
                                    VStack(spacing: AppSpacing.space12) {
                                        heartBar
                                        mood.multilineTextAlignment(.center)
                                    }
                                }
                            }

                            VStack(spacing: AppSpacing.space8) {
                                HStack {
                                    Text(verbatim: "Lv. \(pet.level)")
                                        .font(AppFont.bodyEmphasis)
                                        .foregroundStyle(AppColor.textPrimary)
                                    Spacer()
                                    Text(verbatim: "\(info.progressPercent)%")
                                        .font(AppFont.footnote)
                                        .foregroundStyle(AppColor.textSecondary)
                                }
                                CustomProgressView(progress: info.progress)
                                    .frame(height: 12)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("경험치")
                            .accessibilityValue(
                                info.isMaxLevel
                                    ? String(localized: "레벨 \(pet.level), 최고 레벨")
                                    : String(localized: "레벨 \(pet.level), \(info.progressPercent)퍼센트")
                            )
                            .accessibilityIdentifier("pet.experience")

                            VStack(spacing: AppSpacing.space12) {
                                ForEach(PetCareStat.allCases, id: \.self) { stat in
                                    CareStatRowView(
                                        stat: stat,
                                        value: pet.state[keyPath: stat.keyPath],
                                        isInDanger: pet.state.isInDanger(stat)
                                    )
                                }
                            }

                            let dangerNames = PetCareStat.allCases
                                .filter(pet.state.isInDanger)
                                .map(\.title)
                                .joined(separator: "·")
                            if !dangerNames.isEmpty {
                                Text(String(localized: "\(dangerNames)이(가) 위험해요. 체력이 줄고 있어요."))
                                    .font(AppFont.footnote)
                                    .foregroundStyle(AppColor.error)
                                    .multilineTextAlignment(.center)
                            }

                            LazyVGrid(
                                columns: Array(
                                    repeating: GridItem(.flexible(), spacing: AppSpacing.space12),
                                    count: dynamicTypeSize.isAccessibilitySize ? 1 : 2
                                ),
                                spacing: AppSpacing.space12
                            ) {
                                ForEach(PetCareStat.allCases, id: \.self) { stat in
                                    Button(stat.actionTitle) { store.send(.careButtonTapped(stat)) }
                                        .buttonStyle(.primaryFill)
                                        .disabled(!pet.state.canCare(stat))
                                        .accessibilityIdentifier("pet.care.\(stat.rawValue)")
                                }
                            }

                            if !info.isMaxLevel {
                                Button(String(localized: "레벨업")) { store.send(.levelUpButtonTapped) }
                                    .buttonStyle(.primaryFill)
                                    .disabled(!info.canLevelUp)
                                    .accessibilityIdentifier("pet.levelUp")
                            }
                            if pet.isDead {
                                Button(String(localized: "부활")) { store.send(.reviveButtonTapped) }
                                    .buttonStyle(.primaryFill)
                                    .accessibilityIdentifier("pet.revive")
                            }

                            #if DEBUG
                                Color.clear
                                    .containerRelativeFrame(.vertical) { height, _ in height * 0.3 }
                                HStack(spacing: AppSpacing.space12) {
                                    Button("Lv -1") { store.send(.levelDeltaButtonTapped(-1)) }
                                        .buttonStyle(.primaryFill)
                                        .accessibilityIdentifier("pet.levelMinus")
                                    Button("Lv +1") { store.send(.levelDeltaButtonTapped(1)) }
                                        .buttonStyle(.primaryFill)
                                        .accessibilityIdentifier("pet.levelPlus")
                                }
                            #endif
                        }
                        .padding(.horizontal, AppSpacing.space20)
                    }
                }
                .padding(.bottom, AppSpacing.space20)
            }
            .scrollIndicators(.hidden)
            .clipped()
            .background(AppColor.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("펫 화면 닫기", systemImage: "xmark") { store.send(.closeButtonTapped) }
                        .accessibilityIdentifier("pet.close")
                }
            }
        }
        .toast(message: store.toast) { store.send(.toastDismissed) }
        .alert($store.scope(\.$alert, action: \.alert))
        .onAppear { store.send(.refresh) }
        .onSceneActive { store.send(.refresh) }
    }
}

#if DEBUG
    #Preview("PetView") {
        PetView(store: Store(initialState: PetFeature.State()) {
            PetFeature()
        } withDependencies: {
            $0.petClient.fetchInfo = { PetStatus(pet: .mock) }
            $0.petClient.fetchWeather = { .rain }
        })
    }
#endif
