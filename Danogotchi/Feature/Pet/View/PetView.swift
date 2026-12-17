import ComposableArchitecture
import SwiftUI

struct PetView: View {
    @Bindable var store: StoreOf<PetFeature>
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.space20) {
                    scene
                    if let info = store.info {
                        details(info)
                            .padding(.horizontal, AppSpacing.space20)
                    }
                }
                .padding(.bottom, AppSpacing.space20)
            }
            .scrollIndicators(.hidden)
            // 내용이 상단 바와 홈 인디케이터 아래로 지나가지 않게 안전 영역에서 자른다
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
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.send(.refresh) }
        }
    }

    /// 화면 너비를 채우는 날씨 배경과 그 위의 펫
    private var scene: some View {
        Color.clear
            // 꾸밈 이미지는 접근성 트리에 없어 식별자를 빈 칸에 붙인다. 날씨를 받기 전에는 붙이지 않는다
            .accessibilityIdentifier(store.weatherType.map { "pet.weather.\($0.rawValue)" } ?? "")
            .aspectRatio(3.0 / 2.0, contentMode: .fit)
            .background {
                // 날씨를 받기 전에는 맑음을 그린다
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
    }

    private func details(_ info: PetDisplayInfo) -> some View {
        let pet = info.pet
        return VStack(spacing: AppSpacing.space20) {
            Text(pet.name)
                .font(AppFont.title1)
                .foregroundStyle(AppColor.textPrimary)
                .centeredLinesWhenEnlarged()
                .accessibilityIdentifier("pet.name")

            condition(info)

            experience(info)

            VStack(spacing: AppSpacing.space12) {
                ForEach(PetCareStat.allCases, id: \.self) { stat in
                    CareStatRowView(stat: stat, value: pet.state[keyPath: stat.keyPath])
                }
            }

            danger(pet)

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
    }

    /// 체력 하트와 기분
    @ViewBuilder
    private func condition(_ info: PetDisplayInfo) -> some View {
        let pet = info.pet
        let hearts = HeartBarView(hearts: info.hearts)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("체력")
            .accessibilityValue(String(localized: "\(Int(PetState.maxHP)) 중 \(Int(pet.state.hp))"))
        let mood = Text(pet.isDead ? String(localized: "세상을 떠났어요") : info.mood.title)
            .font(AppFont.headline)
            .foregroundStyle(AppColor.textSecondary)
            .accessibilityIdentifier("pet.mood")
        let row = HStack(spacing: AppSpacing.space12) {
            hearts
            Spacer(minLength: 0)
            mood
        }
        // 기본보다 큰 글자에서 한 줄에 못 놓으면 하트 아래에 둔다
        if dynamicTypeSize > .large {
            ViewThatFits(in: .horizontal) {
                row
                VStack(spacing: AppSpacing.space12) {
                    hearts
                    mood.multilineTextAlignment(.center)
                }
            }
        } else {
            row
        }
    }

    private func experience(_ info: PetDisplayInfo) -> some View {
        let level = info.pet.level
        let percent = Int(info.progress * 100)
        return VStack(spacing: AppSpacing.space8) {
            HStack {
                Text(verbatim: "Lv. \(level)")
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
                ? String(localized: "레벨 \(level), 최고 레벨")
                : String(localized: "레벨 \(level), \(percent)퍼센트")
        )
        .accessibilityIdentifier("pet.experience")
    }

    @ViewBuilder
    private func danger(_ pet: Pet) -> some View {
        let names = PetCareStat.allCases
            .filter { pet.state[keyPath: $0.keyPath] <= PetState.dangerThreshold }
            .map(\.title)
            .joined(separator: "·")
        if !names.isEmpty {
            Text(String(localized: "\(names)이(가) 위험해요. 체력이 줄고 있어요."))
                .font(AppFont.footnote)
                .foregroundStyle(AppColor.error)
                .multilineTextAlignment(.center)
        }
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
