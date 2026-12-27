import ComposableArchitecture
import DesignSystem
import Domain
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
                Button(store.saveButtonTitle) { store.send(.saveButtonTapped) }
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
        .navigationTitle(store.title)
        .navigationBarTitleDisplayMode(.inline)
        .minimalBackButton()
        .toast(message: store.toast) { store.send(.toastDismissed) }
        .alert($store.scope(\.$alert, action: \.alert))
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
