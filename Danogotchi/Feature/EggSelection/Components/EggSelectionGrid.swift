import ComposableArchitecture
import SwiftUI

/// 3열 정사각형 칸
struct EggSelectionGrid: View {
    let store: StoreOf<EggSelectionFeature>

    private let spacing = AppSpacing.space12

    var body: some View {
        GeometryReader { proxy in
            let side = max(floor((proxy.size.width - spacing * 2) / 3), 0)
            ScrollView {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(side), spacing: spacing), count: 3),
                    alignment: .leading,
                    spacing: spacing
                ) {
                    ForEach(store.eggs, id: \.index) { egg in
                        Button {
                            store.send(.eggTapped(egg))
                        } label: {
                            EggCell(item: egg)
                                .frame(width: side, height: side)
                        }
                        .buttonStyle(EggButtonStyle())
                        .disabled(egg.isComingSoon)
                        .accessibilityIdentifier("egg.cell.\(egg.index)")
                        .accessibilityLabel(label(of: egg))
                        .accessibilityAddTraits(egg.isSelected ? .isSelected : [])
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
    }

    private func label(of egg: EggItem) -> String {
        egg.petType.map { String(localized: "\($0.title) 알") } ?? String(localized: "준비중인 알")
    }
}

/// 누르거나 비활성일 때 칸을 흐리게 하지 않는다(준비중 칸의 흐림은 EggCell이 정한다)
private struct EggButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}
