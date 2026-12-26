import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI
import Util
#if DEBUG
    import DomainTesting
#endif

struct ExploreVocabView: View {
    @Bindable var store: StoreOf<ExploreVocabFeature>
    let isCovered: Bool

    @Environment(\.screenPixelSize) private var screenPixelSize

    @State private var themeImage: CGImage?
    @State private var topBarBottom: CGFloat = 0
    @State private var bottomBarTop: CGFloat = 0
    @State private var screenBottom: CGFloat = 0

    var body: some View {
        ZStack {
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
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { screenBottom = $0 }
                .animation(.easeInOut(duration: 0.3), value: themeImage)
            WordCardPager(items: store.items, id: \.word.id) { item in
                CardBlurView(
                    item: item,
                    isSpeaking: store.speakingText == item.cardTitle,
                    onSpeakerTap: { store.send(.speakButtonTapped(item.cardTitle)) },
                    onSaveTap: { store.send(.saveButtonTapped(item)) }
                )
                .padding(.horizontal, AppSpacing.space16)
                .padding(.vertical, max(topBarBottom, screenBottom - bottomBarTop) + AppSpacing.space8)
            }
            .accessibilityHidden(isCovered)
            VStack {
                HStack {
                    CircularIconButton(String(localized: "설정"), systemName: "gearshape") {
                        store.send(.menuButtonTapped(.setting))
                    }
                    .accessibilityIdentifier("explore.setting")
                    Spacer()
                    CircularIconButton(String(localized: "캘린더"), systemName: "calendar") {
                        store.send(.menuButtonTapped(.calendar))
                    }
                    .accessibilityIdentifier("explore.studyStats")
                }
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { topBarBottom = $0 }
                Spacer()
                HStack {
                    CircularIconButton(String(localized: "단어장"), systemName: "square.grid.2x2") {
                        store.send(.menuButtonTapped(.library))
                    }
                    .accessibilityIdentifier("explore.library")
                    Spacer()
                    CircularIconButton(String(localized: "펫"), assetNamed: "pet-icon") {
                        store.send(.menuButtonTapped(.pet))
                    }
                    .accessibilityIdentifier("explore.pet")
                }
                .overlay {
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
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { bottomBarTop = $0 }
            }
            .padding(.horizontal, AppSpacing.space20)
            .padding(.top, AppSpacing.space8)
            .padding(.bottom, AppSpacing.space20)
            .ignoresSafeArea(.keyboard)
        }
        .onAppear { store.send(.refresh) }
        .task { await store.send(.task).finish() }
        .task(id: store.themeImageFileURL) { await loadThemeImage() }
        .alert($store.scope(\.$alert, action: \.alert))
    }

    /// 메인 스레드 밖에서 디코드한 뒤 교차 전환으로 바꾼다
    private func loadThemeImage() async {
        guard let fileURL = store.themeImageFileURL else {
            themeImage = nil
            return
        }
        let image = await Self.decode(fileURL: fileURL, maxPixelSize: Int(screenPixelSize.height))
        guard !Task.isCancelled, let image else { return }
        themeImage = image
    }

    @concurrent private static func decode(fileURL: URL, maxPixelSize: Int) async -> CGImage? {
        ImageDecoder.decode(fileURL: fileURL, maxPixelSize: maxPixelSize)
    }
}

#if DEBUG
    #Preview("ExploreVocabView") {
        ExploreVocabView(store: Store(initialState: ExploreVocabFeature.State()) {
            ExploreVocabFeature()
        } withDependencies: {
            $0.exploreVocabClient.fetchActive = {
                [
                    LearningVocab(word: .mock(bookType: .travel), learningCount: 12, accuracy: 0.65),
                    LearningVocab(word: .mock(word: "banana", meaning: "바나나"), learningCount: 3, accuracy: 0.2)
                ]
            }
        }, isCovered: false)
    }
#endif
