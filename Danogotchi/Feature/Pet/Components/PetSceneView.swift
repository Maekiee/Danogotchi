import ComposableArchitecture
import SwiftUI

/// 화면 너비를 채우는 날씨 배경과 그 위의 펫
struct PetSceneView: View {
    let store: StoreOf<PetFeature>

    var body: some View {
        Color.clear
            .accessibilityIdentifier(store.weatherType.map { "pet.weather.\($0.rawValue)" } ?? "")
            .aspectRatio(3.0 / 2.0, contentMode: .fit)
            .background {
                WeatherSpriteView(type: store.weatherType ?? .clear)
            }
            .overlay(alignment: .bottom) {
                if let info = store.info {
                    PetSpriteView(
                        sheetName: info.pet.type.sheetName(level: info.pet.level),
                        clip: PetSpriteClip(mood: info.mood, isDead: info.pet.isDead)
                    )
                    .frame(width: 160, height: 160)
                    .padding(.bottom, AppSpacing.space20)
                }
            }
    }
}
