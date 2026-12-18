import SwiftUI

/// 위험 수준인 돌봄 수치 안내, 없으면 비어 있음
struct PetDangerNotice: View {
    let state: PetState

    var body: some View {
        let names = PetCareStat.allCases
            .filter { state[keyPath: $0.keyPath] <= PetState.dangerThreshold }
            .map(\.title)
            .joined(separator: "·")
        if !names.isEmpty {
            Text(String(localized: "\(names)이(가) 위험해요. 체력이 줄고 있어요."))
                .font(AppFont.footnote)
                .foregroundStyle(AppColor.error)
                .multilineTextAlignment(.center)
        }
    }
}
