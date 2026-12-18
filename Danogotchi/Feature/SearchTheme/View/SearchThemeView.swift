import ComposableArchitecture
import SwiftUI

struct SearchThemeView: View {
    @Bindable var store: StoreOf<SearchThemeFeature>

    @State private var imageLoader = RemoteImageLoader()

    var body: some View {
        VStack(spacing: 0) {
            SearchThemeHeader(store: store)
            SearchThemeField(store: store)
                .padding(.top, AppSpacing.space12)
                .padding(.horizontal, AppSpacing.space16)
            SearchThemeResults(store: store, loader: imageLoader)
                .padding(.top, AppSpacing.space4)
                .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .bottom) {
            // 고른 사진이 없으면 제출 버튼을 그리지 않는다
            if store.selectedThemeURL != nil {
                Button(submitTitle) { store.send(.submitButtonTapped) }
                    .buttonStyle(.primaryFill)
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
                ToolbarItem(placement: .topBarTrailing) { SearchThemeMyPhotoButton(store: store) }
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
