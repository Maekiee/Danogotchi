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
    }

    @Test func openingBookPushesDetail() async {
        let store = makeStore()
        await store.send(.library(.delegate(.openBook(travelA1))))
        #expect(Array(store.state.path) == [.bookDetail(VocabBookDetailFeature.State(key: travelA1))])
    }

    @Test func addAndEditPushWordForm() async throws {
        let store = makeStore()
        await store.send(.library(.delegate(.openBook(myBookKey))))
        let detailID = try #require(store.state.path.ids.last)

        await store.send(.path(.element(id: detailID, action: .bookDetail(.delegate(.addTapped)))))
        #expect(store.state.path.last == .addVocab(AddVocabFeature.State()))

        try await store.send(.path(.popFrom(id: #require(store.state.path.ids.last))))
        await store.send(.path(.element(id: detailID, action: .bookDetail(.delegate(.editTapped(word))))))
        #expect(store.state.path.last == .addVocab(AddVocabFeature.State(editing: word)))
    }

    @Test func finishedEditPopsToDetailAndShowsToast() async throws {
        let store = makeStore()
        await store.send(.library(.delegate(.openBook(myBookKey))))
        let detailID = try #require(store.state.path.ids.last)
        await store.send(.path(.element(id: detailID, action: .bookDetail(.delegate(.editTapped(word))))))
        let formID = try #require(store.state.path.ids.last)

        await store.send(.path(.element(id: formID, action: .addVocab(.delegate(.editCompleted)))))
        #expect(store.state.path.count == 1)
        #expect(store.state.path[id: detailID, case: \.bookDetail]?.toast == String(localized: "단어가 수정 되었습니다."))
    }

    private func makeStore() -> TestStoreOf<LibraryFlowFeature> {
        let store = TestStore(initialState: LibraryFlowFeature.State()) { LibraryFlowFeature() }
        store.exhaustivity = .off
        return store
    }
}
