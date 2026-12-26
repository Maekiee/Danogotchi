import SwiftUI

/// 화면 가운데에 문구를 0.8초 보인 뒤 `onDismiss`를 부른다
struct ToastModifier: ViewModifier {
    let message: String?
    let onDismiss: () -> Void

    func body(content: Content) -> some View {
        content
            .overlay {
                if let message {
                    Text(message)
                        .font(AppFont.footnote)
                        .foregroundStyle(AppColor.white)
                        .centeredLinesWhenEnlarged()
                        .padding(.vertical, AppSpacing.space12)
                        .padding(.horizontal, AppSpacing.space16)
                        .background(AppColor.black.opacity(0.8), in: RoundedRectangle(cornerRadius: AppRadius.radius8))
                        .padding(.horizontal, AppSpacing.space20)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: message)
            .task(id: message) {
                guard let message else { return }
                AccessibilityNotification.Announcement(message).post()
                do {
                    try await Task.sleep(for: .seconds(0.8))
                } catch {
                    return
                }
                onDismiss()
            }
    }
}

extension View {
    /// 표시할 문구는 Reducer state가 가진다. `onDismiss`에서 문구를 비운다
    public func toast(message: String?, onDismiss: @escaping () -> Void) -> some View {
        modifier(ToastModifier(message: message, onDismiss: onDismiss))
    }
}

#if DEBUG
    #Preview("ToastModifier") {
        @Previewable @State var message: String? = "단어가 추가 되었습니다."
        Button("토스트 보기") { message = "단어가 추가 되었습니다." }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColor.background)
            .toast(message: message) { message = nil }
    }
#endif
