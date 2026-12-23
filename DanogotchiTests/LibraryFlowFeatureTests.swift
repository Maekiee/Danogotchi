import ComposableArchitecture
@testable import Danogotchi
import Foundation
import Testing

@MainActor
final class LibraryFlowFeatureTests {
    private let myBookKey = VocabBookKey(topic: .myBook, level: nil)
    private let word = Vocab(id: UUID(), word: "apple", meaning: "사과", bookType: .myBook, level: nil,
                             partOfSpeech: .noun, sourceWordId: nil, createAt: testBase)

    @Test func closeNotifiesDelegate() async {
        let store = makeStore()
        await store.send(.library(.delegate(.close)))
        await store.receive(\.delegate.close)
        await store.finish()
    }

    @Test func openingBookPushesDetail() async {
        let store = makeStore()
        await store.send(.library(.delegate(.openBook(travelA1)))) {
            $0.path.append(.bookDetail(VocabBookDetailFeature.State(key: travelA1)))
        }
        await store.finish()
    }

    @Test func addAndEditPushWordForm() async throws {
        let store = makeStore()
        await store.send(.library(.delegate(.openBook(myBookKey)))) {
            $0.path.append(.bookDetail(VocabBookDetailFeature.State(key: self.myBookKey)))
        }
        let detailID = try #require(store.state.path.ids.last)

        await store.send(.path(.element(id: detailID, action: .bookDetail(.delegate(.addTapped))))) {
            $0.path.append(.addVocab(AddVocabFeature.State()))
        }

        let formID = try #require(store.state.path.ids.last)
        await store.send(.path(.popFrom(id: formID))) {
            $0.path.pop(from: formID)
        }
        await store.send(.path(.element(id: detailID, action: .bookDetail(.delegate(.editTapped(word)))))) {
            $0.path.append(.addVocab(AddVocabFeature.State(editing: self.word)))
        }
        await store.finish()
    }

    @Test func finishedEditPopsToDetailAndShowsToast() async throws {
        let store = makeStore()
        await store.send(.library(.delegate(.openBook(myBookKey)))) {
            $0.path.append(.bookDetail(VocabBookDetailFeature.State(key: self.myBookKey)))
        }
        let detailID = try #require(store.state.path.ids.last)
        await store.send(.path(.element(id: detailID, action: .bookDetail(.delegate(.editTapped(word)))))) {
            $0.path.append(.addVocab(AddVocabFeature.State(editing: self.word)))
        }
        let formID = try #require(store.state.path.ids.last)

        await store.send(.path(.element(id: formID, action: .addVocab(.delegate(.editCompleted))))) {
            $0.path.pop(from: formID)
            $0.path[id: detailID, case: \.bookDetail]?.toast = String(localized: "단어가 수정 되었습니다.")
        }
        await store.finish()
    }

    private func makeStore() -> TestStoreOf<LibraryFlowFeature> {
        TestStore(initialState: LibraryFlowFeature.State()) { LibraryFlowFeature() }
    }
}
