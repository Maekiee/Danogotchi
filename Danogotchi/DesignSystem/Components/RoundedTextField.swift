import SwiftUI

/// 둥근 테두리 입력칸. 자동 대문자·자동 수정을 끈다
public struct RoundedTextField: View {
    let placeholder: String
    @Binding var text: String

    @FocusState private var isFocused: Bool

    public init(placeholder: String, text: Binding<String>) {
        self.placeholder = placeholder
        _text = text
    }

    public var body: some View {
        TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(AppColor.gray45))
            .font(AppFont.title2)
            .foregroundStyle(AppColor.textPrimary)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .focused($isFocused)
            .padding(.horizontal, AppSpacing.space20)
            .frame(minHeight: 48)
            .background(AppColor.card, in: RoundedRectangle(cornerRadius: AppRadius.radius20))
            .roundedBorder(AppColor.gray30, width: AppBorder.thin, radius: AppRadius.radius20)
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
    }
}

#if DEBUG
    #Preview("RoundedTextField") {
        @Previewable @State var empty = ""
        @Previewable @State var filled = "apple"
        VStack(spacing: AppSpacing.space16) {
            RoundedTextField(placeholder: "단어", text: $empty)
            RoundedTextField(placeholder: "단어", text: $filled)
        }
        .padding(AppSpacing.space20)
        .background(AppColor.background)
    }
#endif
