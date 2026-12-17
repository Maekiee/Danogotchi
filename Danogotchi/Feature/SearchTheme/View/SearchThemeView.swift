import ComposableArchitecture
import SwiftUI

struct SearchThemeView: View {
    @Bindable var store: StoreOf<SearchThemeFeature>

    @State private var imageLoader = RemoteImageLoader()

    var body: some View {
        VStack(spacing: 0) {
            header
            SearchThemeField(store: store)
                .padding(.top, AppSpacing.space12)
                .padding(.horizontal, AppSpacing.space16)
            results
                .padding(.top, AppSpacing.space4)
                .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .bottom) {
            // 고른 사진이 없으면 제출 버튼을 그리지 않는다
            if store.selectedThemeURL != nil {
                PrimaryFillButton(title: submitTitle) { store.send(.submitButtonTapped) }
                    .accessibilityIdentifier("searchTheme.submit")
                    .disabled(store.isSaving)
                    .padding(AppSpacing.space20)
            }
        }
        // 키보드가 올라와도 목록과 제출 버튼은 제자리에 둔다
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .background(AppColor.background)
        .toolbar(store.mode == .onboarding ? .hidden : .visible, for: .navigationBar)
        .toolbar {
            if store.mode == .settings {
                ToolbarItem(placement: .topBarTrailing) { myPhotoButton() }
            }
        }
        .onAppear {
            CrashReporter.screenDidAppear("SearchThemeViewController")
            store.send(.appeared)
        }
        .alert($store.scope(state: \.alert, action: \.alert))
    }

    private var submitTitle: String {
        store.mode == .onboarding ? String(localized: "시작하기") : String(localized: "수정하기")
    }

    private var header: some View {
        Text("배경 테마를 골라주세요")
            .font(AppFont.screenTitle)
            .foregroundStyle(AppColor.textPrimary)
            .padding(.trailing, 44 + AppSpacing.space8)
            .frame(maxWidth: .infinity, alignment: .leading)
            // 버튼은 제목 줄의 높이를 늘리지 않는다
            .overlay(alignment: .trailing) {
                if store.mode == .onboarding {
                    myPhotoButton(minSize: 44)
                        .imageScale(.large)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
            }
            .padding(.top, AppSpacing.space16)
            .padding(.horizontal, AppSpacing.space20)
    }

    private func myPhotoButton(minSize: CGFloat? = nil) -> some View {
        Button {
            store.send(.myPhotoButtonTapped)
        } label: {
            Image(systemName: "photo.on.rectangle")
                .frame(minWidth: minSize, minHeight: minSize)
        }
        .tint(AppColor.textPrimary)
        .accessibilityLabel("내 사진으로 지정")
        .accessibilityIdentifier("searchTheme.myPhoto")
        .disabled(store.isSaving)
    }

    private var results: some View {
        WaterfallColumns(items: store.images, aspectRatio: \.aspectRatio) {
            store.send(.endReached)
        } cell: { image in
            let isSelected = image.themeImageUrl == store.selectedThemeURL
            Button {
                store.send(.imageTapped(image))
            } label: {
                ThemeImageCell(item: image, isSelected: isSelected, loader: imageLoader)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("searchTheme.cell.\(image.id)")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
        // 검색어가 바뀌면 목록을 맨 위에서 다시 보여 준다
        .id(store.query)
        // 저장 중에는 사진을 고르지 못한다
        .allowsHitTesting(!store.isSaving)
        .overlay {
            if store.isEmptyResult {
                Text("검색 결과가 없습니다")
                    .font(AppFont.footnote)
                    .foregroundStyle(AppColor.textPrimary)
                    .centeredLinesAtAccessibilitySizes()
                    .padding(.horizontal, AppSpacing.space20)
            }
            if store.isSaving {
                ProgressView()
                    .controlSize(.large)
                    .tint(AppColor.textPrimary)
            }
        }
    }
}

/// 검색어를 이 뷰만 읽어서 글자를 칠 때 목록을 다시 계산하지 않는다
private struct SearchThemeField: View {
    @Bindable var store: StoreOf<SearchThemeFeature>

    var body: some View {
        RoundedTextField(placeholder: String(localized: "이미지를 검색해주세요"), text: $store.searchText)
            .accessibilityIdentifier("searchTheme.searchField")
            .onSubmit { store.send(.searchSubmitted) }
            .disabled(store.isSaving)
    }
}

#if DEBUG
    #Preview("SearchThemeView") {
        SearchThemeView(
            store: Store(initialState: SearchThemeFeature.State(mode: .onboarding)) {
                SearchThemeFeature()
            } withDependencies: {
                $0.searchThemeClient.search = { query, page in
                    SearchPhotoEntity(total: 12, totalPages: 2, results: (0..<6).map { index in
                        PhotoEntity(
                            id: "\(query)-\(page)-\(index)", width: 100, height: 120 + index * 30,
                            urls: ImageURLEntity(raw: "\(page)-\(index)", small: "", full: "", regular: "", thumb: "")
                        )
                    })
                }
            }
        )
    }
#endif
