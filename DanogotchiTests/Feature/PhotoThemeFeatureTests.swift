import ComposableArchitecture
@testable import Domain
@testable import FeatureSetup
@testable import FeatureSupport
import Foundation
import Testing
import UIKit

@MainActor
final class PhotoThemeFeatureTests {
    private let crop: PhotoThemeCrop
    private let photo: (data: Data, image: CGImage)
    private let retryAlert = AlertState<Never>.notice(TextState("잠시후 다시 시도해주세요"))

    init() throws {
        crop = try #require(PhotoThemeCrop(CGRect(x: 0.25, y: 0, width: 0.5, height: 1)))
        photo = try solidImage(color: .blue)
    }

    // MARK: - 사진 고르기

    @Test func firstAppearanceOpensPickerOnce() async {
        let store = makeStore()
        await store.send(.appeared) {
            $0.hasAppeared = true
            $0.isPickerPresented = true
        }
        await store.send(.binding(.set(\.isPickerPresented, false))) {
            $0.isPickerPresented = false
        }
        await store.send(.appeared)
        await store.finish()
    }

    @Test func loadedPhotoShowsPreviewAndEnablesConfirm() async {
        let store = makeStore(state: PhotoThemeFeature.State(loadStatus: .loading))
        #expect(!store.state.canConfirm)
        #expect(store.state.pickerTitle == String(localized: "사진첩에서 사진 고르기"))

        await store.send(.photoResponse(.success(photo))) {
            $0.loadStatus = .idle
            $0.imageData = self.photo.data
            $0.previewImage = self.photo.image
        }
        #expect(store.state.canConfirm)
        #expect(store.state.pickerTitle == String(localized: "다른 사진 고르기"))
        await store.finish()
    }

    @Test func unsupportedFormatClearsPhotoAndShowsFormatSpecificMessage() async {
        let store = makeStore(state: makeLoadedState())
        await store.send(.photoResponse(.failure(PhotoThemeError.unsupportedFormat))) {
            $0.imageData = nil
            $0.previewImage = nil
            $0.alert = .notice(TextState("지원하지 않는 이미지 형식이에요. 다른 사진을 선택해주세요"))
        }
        #expect(!store.state.canConfirm)
        await store.finish()
    }

    @Test func transferFailureEndsLoadingAndIsReportedOnce() async {
        let reportCount = LockIsolated(0)
        let store = makeStore(state: PhotoThemeFeature.State(loadStatus: .loading)) {
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.photoResponse(.failure(PhotoThemeError.transferFailed))) {
            $0.loadStatus = .idle
            $0.alert = self.retryAlert
        }
        #expect(reportCount.value == 1)
        await store.finish()
    }

    // MARK: - 저장

    @Test func confirmWithoutPhotoOrWhileBusyDoesNotSave() async {
        for state in [
            PhotoThemeFeature.State(), makeLoadedState(loadStatus: .loading), makeLoadedState(saveStatus: .saving)
        ] {
            let store = makeStore(state: state)
            #expect(!store.state.canConfirm)
            await store.send(.confirmButtonTapped(crop))
            await store.finish()
        }
    }

    @Test func confirmSavesPhotoWithCropThenNotifies() async {
        let saved = LockIsolated<[(data: Data, crop: PhotoThemeCrop)]>([])
        let store = makeStore(state: makeLoadedState()) {
            $0.save = { data, crop in saved.withValue { $0.append((data, crop)) } }
        }
        await store.send(.confirmButtonTapped(crop)) {
            $0.saveStatus = .saving
        }
        await store.receive(\.saveResponse) {
            $0.saveStatus = .idle
        }
        await store.receive(\.delegate.themeSaved)
        #expect(saved.value.map(\.data) == [photo.data])
        #expect(saved.value.map(\.crop) == [crop])
        await store.finish()
    }

    @Test func saveFailureKeepsPhotoAndAllowsRetry() async {
        let fails = LockIsolated(true)
        let reportCount = LockIsolated(0)
        let store = makeStore(state: makeLoadedState()) {
            $0.save = { _, _ in if fails.value { throw CocoaError(.fileWriteOutOfSpace) } }
            $0.reportError = { _ in reportCount.withValue { $0 += 1 } }
        }
        await store.send(.confirmButtonTapped(crop)) {
            $0.saveStatus = .saving
        }
        await store.receive(\.saveResponse) {
            $0.saveStatus = .idle
            $0.alert = self.retryAlert
        }
        #expect(reportCount.value == 1, "저장 실패는 한 번 보고한다")
        #expect(store.state.canConfirm, "실패해도 사진이 남아 다시 시도할 수 있다")

        fails.setValue(false)
        await store.send(.alert(.dismiss)) {
            $0.alert = nil
        }
        await store.send(.confirmButtonTapped(crop)) {
            $0.saveStatus = .saving
        }
        await store.receive(\.saveResponse) {
            $0.saveStatus = .idle
        }
        await store.receive(\.delegate.themeSaved)
        await store.finish()
    }

    @Test func closeButtonTappedSendsClose() async {
        let store = makeStore()
        await store.send(.closeButtonTapped)
        await store.receive(\.delegate.close)
        await store.finish()
    }

    private func makeLoadedState(
        loadStatus: PhotoThemeFeature.State.LoadStatus = .idle, saveStatus: PhotoThemeFeature.State.SaveStatus = .idle
    ) -> PhotoThemeFeature.State {
        PhotoThemeFeature.State(
            previewImage: photo.image, imageData: photo.data, loadStatus: loadStatus, saveStatus: saveStatus
        )
    }

    private func makeStore(
        state: PhotoThemeFeature.State = PhotoThemeFeature.State(), _ update: (inout PhotoThemeClient) -> Void = { _ in }
    ) -> TestStoreOf<PhotoThemeFeature> {
        TestStore(initialState: state) {
            PhotoThemeFeature()
        } withDependencies: {
            update(&$0.photoThemeClient)
        }
    }
}

/// 단색 8×8 PNG, 사진첩에서 받은 바이트와 디코딩된 미리보기 한 쌍
private func solidImage(color: UIColor) throws -> (data: Data, image: CGImage) {
    let data = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).pngData { context in
        color.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
    }
    return try (data, #require(UIImage(data: data)?.cgImage))
}
