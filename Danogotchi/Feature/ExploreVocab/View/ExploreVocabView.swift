import ComposableArchitecture
import SwiftUI

struct ExploreVocabView: View {
    @Bindable var store: StoreOf<ExploreVocabFeature>
    let backgroundMaxPixelSize: Int
    /// 전체 화면으로 띄운 흐름에 가려져 있는지
    let isCovered: Bool

    @State private var themeImage: CGImage?

    var body: some View {
        ZStack {
            background
            WordCardPager(ids: store.items.map(\.word.id)) { index in
                card(store.items[index])
            }
            // fullScreenCover는 아래 화면을 접근성 트리에 남긴다. 띄운 화면의 같은 단어와 섞이지 않게 카드를 뺀다
            .accessibilityHidden(isCovered)
            buttons
        }
        .onAppear {
            CrashReporter.screenDidAppear("ExploreVocabViewController")
            store.send(.refresh)
        }
        .task { await store.send(.task).finish() }
        .task(id: store.themeImageFileURL) { await loadThemeImage() }
        .alert($store.scope(state: \.alert, action: \.alert))
    }

    private var background: some View {
        AppColor.background
            .overlay {
                if let themeImage {
                    Image(decorative: themeImage, scale: 1)
                        .resizable()
                        .scaledToFill()
                        .id(themeImage)
                        .transition(.opacity)
                }
            }
            .clipped()
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.3), value: themeImage)
    }

    private var buttons: some View {
        VStack {
            HStack {
                menuButton(.setting, systemName: "gearshape", identifier: "explore.setting")
                Spacer()
                menuButton(.calendar, systemName: "calendar", identifier: "explore.studyStats")
            }
            Spacer()
            HStack {
                menuButton(.library, systemName: "square.grid.2x2", identifier: "explore.library")
                Spacer()
                CircularIconButton(assetNamed: "pet-icon") { store.send(.menuButtonTapped(.pet)) }
                    .accessibilityIdentifier("explore.pet")
            }
            .overlay { startLearningButton }
        }
        .padding(.horizontal, AppSpacing.space20)
        .padding(.top, AppSpacing.space8)
        .padding(.bottom, AppSpacing.space20)
        // 온보딩의 키보드가 내려가는 동안 아래 버튼이 밀려 올라가지 않게 한다
        .ignoresSafeArea(.keyboard)
    }

    private var startLearningButton: some View {
        Button {
            store.send(.startLearningButtonTapped)
        } label: {
            HStack(spacing: AppSpacing.space4) {
                Image(systemName: "graduationcap")
                    .font(.system(size: 18, weight: .medium))
                    .accessibilityHidden(true)
                Text("학습하기")
                    .font(AppFont.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(AppColor.white)
            .padding(.leading, AppSpacing.space12)
            .padding(.trailing, AppSpacing.space16)
            .frame(minHeight: AppSpacing.space24 * 2)
            .background(AppColor.black.opacity(0.25), in: Capsule())
            .background {
                Capsule()
                    .fill(.regularMaterial)
                    .environment(\.colorScheme, .dark)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("explore.startLearning")
    }

    private func menuButton(
        _ menu: ExploreVocabFeature.Menu, systemName: String, identifier: String
    ) -> some View {
        CircularIconButton(systemName: systemName) { store.send(.menuButtonTapped(menu)) }
            .accessibilityIdentifier(identifier)
    }

    private func card(_ item: VocabDisplayInfo) -> some View {
        CardBlurView(
            title: item.cardTitle,
            subtitle: item.cardSubtitle,
            learningCount: item.learningCount,
            progress: item.accuracy,
            isSpeaking: store.speakingText == item.cardTitle,
            isSaved: item.isSaved,
            showsSaveButton: item.word.isSaveable,
            onSpeakerTap: { store.send(.speakButtonTapped(item.cardTitle)) },
            onSaveTap: { store.send(.saveButtonTapped(item)) }
        )
        .padding(.horizontal, AppSpacing.space16)
        // 큰 글자에서 길어진 카드가 버튼 밑으로 들어가지 않게 함(상단 안전 영역 최대 68 + 여백 8 + 버튼 48보다 크게)
        .padding(.vertical, 128)
    }

    /// 메인 스레드 밖에서 디코드한 뒤 교차 전환으로 바꾼다
    private func loadThemeImage() async {
        guard let fileURL = store.themeImageFileURL else {
            themeImage = nil
            return
        }
        let image = await Self.decode(fileURL: fileURL, maxPixelSize: backgroundMaxPixelSize)
        guard !Task.isCancelled, let image else { return }
        themeImage = image
    }

    @concurrent private static func decode(fileURL: URL, maxPixelSize: Int) async -> CGImage? {
        ImageDecoder.decode(fileURL: fileURL, maxPixelSize: maxPixelSize)
    }
}
