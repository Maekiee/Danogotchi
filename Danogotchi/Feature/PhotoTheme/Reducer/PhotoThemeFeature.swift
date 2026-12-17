import ComposableArchitecture
import OSLog
import PhotosUI
import SwiftUI

@Reducer
struct PhotoThemeFeature {
    private static let retryMessage = TextState("잠시후 다시 시도해주세요")
    private static let unsupportedMessage = TextState("지원하지 않는 이미지 형식이에요. 다른 사진을 선택해주세요")

    @ObservableState
    struct State: Equatable {
        var pickedItem: PhotosPickerItem?
        var isPickerPresented = false
        @Presents var alert: AlertState<Never>?
        var previewImage: CGImage?
        var imageData: Data?
        var isLoading = false
        var isSaving = false
        var crop: PhotoThemeCrop?
        var hasCrop = false
        var showsCloseButton = false
        var hasAppeared = false

        var canConfirm: Bool { imageData != nil && hasCrop && !isSaving && !isLoading }
    }

    enum Action: BindableAction {
        case binding(BindingAction<State>)
        case appeared
        case imageLoaded(data: Data, image: CGImage?)
        case imageLoadFailed(Error)
        case cropChanged(CGRect, CGImage)
        case confirmTapped
        case saveResponse(Result<Void, Error>)
        case closeButtonTapped
        case alert(PresentationAction<Never>)
        case delegate(Delegate)

        @CasePathable
        enum Delegate {
            case themeSaved
            case close
        }
    }

    enum CancelID { case load }

    @Dependency(\.photoThemeClient) var client

    var body: some ReducerOf<Self> {
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .appeared:
                // 첫 등장에서 한 번만 사진 선택기를 연다
                guard !state.hasAppeared else { return .none }
                state.hasAppeared = true
                state.isPickerPresented = true
                return .none

            case .binding(\.pickedItem):
                guard let item = state.pickedItem else { return .none }
                state.isLoading = true

                let maxPixelSize = client.previewPixelSize
                return .run { send in
                    guard let data = try await item.loadTransferable(type: Data.self) else {
                        throw PhotoThemeError.transferFailed
                    }
                    let image = ImageDecoder.decode(data: data, maxPixelSize: maxPixelSize)
                    await send(.imageLoaded(data: data, image: image))
                } catch: { error, send in
                    await send(.imageLoadFailed(error))
                }
                .cancellable(id: CancelID.load, cancelInFlight: true)

            case .binding:
                return .none

            case let .imageLoaded(data, image):
                state.isLoading = false
                state.crop = nil
                state.hasCrop = false
                guard let image else {
                    state.imageData = nil
                    state.previewImage = nil
                    AppLogger.ui.error("사진첩 테마 처리 실패: \(String(describing: PhotoThemeError.unsupportedFormat), privacy: .public)")
                    state.alert = .notice(Self.unsupportedMessage)
                    return .none
                }

                state.imageData = data
                state.previewImage = image
                return .none

            case let .imageLoadFailed(error):
                state.isLoading = false
                fail(&state, with: error)
                return .none

            case let .cropChanged(rect, image):
                guard !state.isSaving, !state.isLoading, state.previewImage === image else { return .none }
                state.crop = PhotoThemeCrop(rect)
                state.hasCrop = state.crop != nil
                return .none

            case .confirmTapped:
                guard state.canConfirm, let imageData = state.imageData, let crop = state.crop else { return .none }
                state.isSaving = true

                return .run { [client] send in
                    try await client.save(imageData, crop)
                    await send(.saveResponse(.success(())))
                } catch: { error, send in
                    await send(.saveResponse(.failure(error)))
                }

            case .saveResponse(.success):
                state.isSaving = false
                return .send(.delegate(.themeSaved))

            case let .saveResponse(.failure(error)):
                state.isSaving = false
                fail(&state, with: error)
                return .none

            case .closeButtonTapped:
                return .send(.delegate(.close))

            case .alert, .delegate:
                return .none
            }
        }
        .ifLet(\.$alert, action: \.alert)
    }

    private func fail(_ state: inout State, with error: Error) {
        AppLogger.ui.error("사진첩 테마 처리 실패: \(String(describing: error), privacy: .public)")
        client.reportError(error)
        state.alert = .notice(Self.message(for: error))
    }

    private static func message(for error: Error) -> TextState {
        if case PhotoThemeError.unsupportedFormat = error { return unsupportedMessage }
        return retryMessage
    }
}
