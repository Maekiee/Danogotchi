import ComposableArchitecture
import SwiftUI

struct SettingFlowView: View {
    private static let inquiryRecipient = "pdwssf@gmail.com"

    @Bindable var store: StoreOf<SettingFlowFeature>
    /// 내 사진 테마를 자를 화면 비율
    let screenAspectRatio: CGFloat

    var body: some View {
        NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
            SettingView(store: store.scope(state: \.setting, action: \.setting))
        } destination: { store in
            switch store.case {
            case let .searchTheme(store): SearchThemeView(store: store)
            case let .photoTheme(store): PhotoThemeView(store: store, targetAspectRatio: screenAspectRatio)
            }
        }
        .sheet(isPresented: Binding($store.mailBody), onDismiss: { store.send(.mailDismissed) }, content: {
            MailComposeView(
                recipient: Self.inquiryRecipient,
                subject: String(localized: "앱 문의하기"),
                messageBody: store.mailBody ?? ""
            ) { store.send(.mailFinished($0)) }
                .ignoresSafeArea()
        })
        .fullScreenCover(
            isPresented: $store.isPrivacyPolicyPresented,
            onDismiss: { CrashReporter.screenDidAppear("SettingTabViewController") },
            content: {
                if let url = SettingFlowFeature.privacyPolicyURL {
                    SafariView(url: url)
                        .ignoresSafeArea()
                }
            }
        )
        .alert($store.scope(state: \.alert, action: \.alert))
    }
}
