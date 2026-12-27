import ComposableArchitecture
import Domain
import FeatureSupport
import OSLog
import PhotosUI
import SwiftUI
import Util

@Reducer
public struct PhotoThemeFeature {
    private static let retryMessage = TextState("잠시후 다시 시도해주세요")
    private static let unsupportedMessage = TextState("지원하지 않는 이미지 형식이에요. 다른 사진을 선택해주세요")

    @ObservableState
    public struct State: Equatable, Sendable {
        enum LoadStatus: Equatable { case idle, loading }
        enum SaveStatus: Equatable { case idle, saving }

        var pickedItem: PhotosPickerItem?
        var isPickerPresented = false
        @Presents var alert: AlertState<Never>?
        var previewImage: CGImage?
        var imageData: Data?
        var loadStatus = LoadStatus.idle
        var saveStatus = SaveStatus.idle
        var showsCloseButton = false
        var hasAppeared = false

        var isBusy: Bool { loadStatus == .loading || saveStatus == .saving }
        var canConfirm: Bool { imageData != nil && !isBusy }
        var pickerTitle: String {
            previewImage == nil ? String(localized: "사진첩에서 사진 고르기") : String(localized: "다른 사진 고르기")
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case appeared
        case photoPicked(PhotosPickerItem?)
        case photoResponse(Result<(data: Data, image: CGImage), Error>)
        case confirmButtonTapped(PhotoThemeCrop)
        case saveResponse(Result<Void, Error>)
        case closeButtonTapped
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        public enum Delegate: Equatable {
            case themeSaved
            case close
        }
    }

    private enum CancelID { case load }

    @Dependency(\.photoThemeClient) var client

    public var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .appeared:
                guard !state.hasAppeared else { return .none }
                state.hasAppeared = true
                state.isPickerPresented = true
                return .none

            case let .photoPicked(item):
                state.pickedItem = item
                guard let item else { return .none }
                state.loadStatus = .loading
                return .run { [client] send in
                    await send(.photoResponse(Result {
                        guard let data = try await item.loadTransferable(type: Data.self) else {
                            throw PhotoThemeError.transferFailed
                        }
                        guard let image = await ImageDecoder.decode(data: data, maxPixelSize: client.previewPixelSize()) else {
                            throw PhotoThemeError.unsupportedFormat
                        }
                        return (data, image)
                    }))
                }
                .cancellable(id: CancelID.load, cancelInFlight: true)

            case let .photoResponse(.success(photo)):
                state.loadStatus = .idle
                state.imageData = photo.data
                state.previewImage = photo.image
                return .none

            case .photoResponse(.failure(PhotoThemeError.unsupportedFormat)):
                state.loadStatus = .idle
                state.imageData = nil
                state.previewImage = nil
                AppLogger.ui.failure("사진첩 테마 처리 실패", PhotoThemeError.unsupportedFormat)
                state.alert = .notice(Self.unsupportedMessage)
                return .none

            case let .photoResponse(.failure(error)):
                state.loadStatus = .idle
                fail(&state, with: error)
                return .none

            case let .confirmButtonTapped(crop):
                guard state.canConfirm, let imageData = state.imageData else { return .none }
                state.saveStatus = .saving
                return .run { [client] send in
                    await send(.saveResponse(Result { try await client.save(imageData, crop) }))
                }

            case .saveResponse(.success):
                state.saveStatus = .idle
                return .send(.delegate(.themeSaved))

            case let .saveResponse(.failure(error)):
                state.saveStatus = .idle
                fail(&state, with: error)
                return .none

            case .closeButtonTapped:
                return .send(.delegate(.close))

            case .binding, .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }

    private func fail(_ state: inout State, with error: Error) {
        AppLogger.ui.failure("사진첩 테마 처리 실패", error)
        client.reportError(error)
        state.alert = .notice(Self.message(for: error))
    }

    private static func message(for error: Error) -> TextState {
        if case PhotoThemeError.unsupportedFormat = error { return unsupportedMessage }
        return retryMessage
    }
}
