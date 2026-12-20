import ComposableArchitecture
import SwiftUI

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
                            let mood = Text(pet.isDead ? String(localized: "세상을 떠났어요") : info.mood.title)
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

                            let percent = Int(info.progress * 100)
                            VStack(spacing: AppSpacing.space8) {
                                HStack {
                                    Text(verbatim: "Lv. \(pet.level)")
                                        .font(AppFont.bodyEmphasis)
                                        .foregroundStyle(AppColor.textPrimary)
                                    Spacer()
                                    Text(verbatim: "\(percent)%")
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
                                    : String(localized: "레벨 \(pet.level), \(percent)퍼센트")
                            )
                            .accessibilityIdentifier("pet.experience")

                            VStack(spacing: AppSpacing.space12) {
                                ForEach(PetCareStat.allCases, id: \.self) { stat in
                                    CareStatRowView(stat: stat, value: pet.state[keyPath: stat.keyPath])
                                }
                            }

                            let dangerNames = PetCareStat.allCases
                                .filter { pet.state[keyPath: $0.keyPath] <= PetState.dangerThreshold }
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
                                    Button(stat.actionTitle) { store.send(.careTapped(stat)) }
                                        .buttonStyle(.primaryFill)
                                        .disabled(pet.isDead || pet.state[keyPath: stat.keyPath] >= PetState.careThreshold)
                                        .accessibilityIdentifier("pet.care.\(stat.rawValue)")
                                }
                            }

                            if !info.isMaxLevel {
                                Button(String(localized: "레벨업")) { store.send(.levelUpTapped) }
                                    .buttonStyle(.primaryFill)
                                    .disabled(!info.canLevelUp || pet.isDead)
                                    .accessibilityIdentifier("pet.levelUp")
                            }
                            if pet.isDead {
                                Button(String(localized: "부활")) { store.send(.reviveTapped) }
                                    .buttonStyle(.primaryFill)
                                    .accessibilityIdentifier("pet.revive")
                            }

                            #if DEBUG
                                Color.clear
                                    .containerRelativeFrame(.vertical) { height, _ in height * 0.3 }
                                HStack(spacing: AppSpacing.space12) {
                                    Button("Lv -1") { store.send(.levelDeltaTapped(-1)) }
                                        .buttonStyle(.primaryFill)
                                        .accessibilityIdentifier("pet.levelMinus")
                                    Button("Lv +1") { store.send(.levelDeltaTapped(1)) }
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
                    Button {
                        store.send(.closeButtonTapped)
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityIdentifier("pet.close")
                }
            }
        }
        .toast(message: store.toast) { store.send(.toastDismissed) }
        .alert($store.scope(state: \.alert, action: \.alert))
        .onAppear {
            CrashReporter.screenDidAppear("PetViewController")
            store.send(.refresh)
        }
        .onSceneActive { store.send(.refresh) }
    }
}

#if DEBUG
    #Preview("PetView") {
        PetView(store: Store(initialState: PetFeature.State()) {
            PetFeature()
        } withDependencies: {
            let pet = Pet(
                id: UUID(), type: .sprout, name: "다노", level: 1, experience: 500,
                state: PetState(satiety: 70, hydration: 15, fun: 90, cleanliness: 50, hp: 26, updatedAt: .now),
                createAt: .now
            )
            $0.petClient.fetchInfo = { PetDisplayInfo(pet: pet) }
            $0.petClient.fetchWeather = { .rain }
        })
    }
#endif
