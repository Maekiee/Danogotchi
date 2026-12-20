import SwiftUI

/// 화면을 닫는 xmark 버튼, 터치 영역 44pt와 VoiceOver 라벨을 함께 둔다
struct CloseButton: View {
    let label: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .frame(minWidth: 44, minHeight: 44)
        }
        .accessibilityLabel(label)
    }
}
