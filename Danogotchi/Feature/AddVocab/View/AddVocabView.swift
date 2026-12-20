import ComposableArchitecture
import SwiftUI

struct AddVocabView: View {
    @Bindable var store: StoreOf<AddVocabFeature>

    var body: some View {
        ScrollView {
            VStack(spacing: AppSpacing.space16) {
                RoundedTextField(placeholder: String(localized: "단어"), text: $store.word)
                    .accessibilityIdentifier("addVocab.word")
                RoundedTextField(placeholder: String(localized: "뜻"), text: $store.meaning)
                    .accessibilityIdentifier("addVocab.meaning")
                Picker(selection: $store.partOfSpeech) {
                    ForEach(PartOfSpeech.allCases, id: \.self) { partOfSpeech in
                        Text(verbatim: partOfSpeech.title)
                    }
                } label: {
                    EmptyView()
                }
                .pickerStyle(.segmented)
                .frame(height: 40)
                .accessibilityIdentifier("addVocab.partOfSpeech")
                Button(store.isEditing ? String(localized: "수정") : String(localized: "저장")) {
                    store.send(.saveButtonTapped)
                }
                .buttonStyle(.primaryFill)
                .disabled(!store.canSave)
                .accessibilityIdentifier("addVocab.save")
                .padding(.top, AppSpacing.space16)
            }
            .padding(.horizontal, AppSpacing.space20)
            .padding(.top, AppSpacing.space24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .background(AppColor.background)
        .navigationTitle(Text(verbatim: store.isEditing ? "Edit a word" : "Add a word"))
        .navigationBarTitleDisplayMode(.inline)
        .minimalBackButton()
        .toast(message: store.toast) { store.send(.toastDismissed) }
        .onAppear { CrashReporter.screenDidAppear("AddVocabViewController") }
        .alert($store.scope(state: \.alert, action: \.alert))
    }
}

#if DEBUG
    #Preview("AddVocabView") {
        NavigationStack {
            AddVocabView(store: Store(initialState: AddVocabFeature.State()) {
                AddVocabFeature()
            } withDependencies: {
                $0.addVocabClient.add = { _, _, _ in }
            })
        }
    }
#endif
