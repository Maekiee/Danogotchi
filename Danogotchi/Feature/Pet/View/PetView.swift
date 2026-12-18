import ComposableArchitecture
import SwiftUI

struct PetView: View {
    @Bindable var store: StoreOf<PetFeature>
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.space20) {
                    PetSceneView(store: store)
                    PetDetailsView(store: store)
                }
                .padding(.bottom, AppSpacing.space20)
            }
            .scrollIndicators(.hidden)
            // 내용이 상단 바와 홈 인디케이터 아래로 지나가지 않게 안전 영역에서 자른다
            .clipped()
            .background(AppColor.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        store.send(.closeButtonTapped)
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityIdentifier("pet.close")
                }
            }
        }
        .toast(message: store.toast) { store.send(.toastDismissed) }
        .alert($store.scope(state: \.alert, action: \.alert))
        .onAppear {
            CrashReporter.screenDidAppear("PetViewController")
            store.send(.refresh)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.send(.refresh) }
        }
    }
}

#if DEBUG
    #Preview("PetView") {
        PetView(store: Store(initialState: PetFeature.State()) {
            PetFeature()
        } withDependencies: {
            let pet = Pet(
                id: UUID(), type: .sprout, name: "다노", level: 1, experience: 500,
                state: PetState(satiety: 70, hydration: 15, fun: 90, cleanliness: 50, hp: 26, updatedAt: .now),
                createAt: .now
            )
            $0.petClient.fetchInfo = { PetDisplayInfo(pet: pet) }
            $0.petClient.fetchWeather = { .rain }
        })
    }
#endif
