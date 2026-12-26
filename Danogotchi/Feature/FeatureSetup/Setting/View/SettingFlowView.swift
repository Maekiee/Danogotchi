import ComposableArchitecture
import DesignSystem
import Domain
import SwiftUI

public struct SettingFlowView: View {
    private static let inquiryRecipient = "pdwssf@gmail.com"

    @Bindable var store: StoreOf<SettingFlowFeature>

    public init(store: StoreOf<SettingFlowFeature>) {
        self.store = store
    }

    public var body: some View {
        NavigationStack(path: $store.scope(\.path, action: \.path)) {
            SettingView(store: store.scope(\.setting, action: \.setting))
        } destination: { store in
            switch store.case {
            case let .searchTheme(store): SearchThemeView(store: store)
            case let .photoTheme(store): PhotoThemeView(store: store)
            }
        }
        .sheet(isPresented: Binding($store.inquiryInfo), onDismiss: { store.send(.mailDismissed) }, content: {
            MailComposeView(
                recipient: Self.inquiryRecipient,
                subject: String(localized: "앱 문의하기"),
                messageBody: store.inquiryInfo.map(inquiryBody) ?? ""
            ) { store.send(.mailFinished($0)) }
                .ignoresSafeArea()
        })
        .fullScreenCover(
            isPresented: $store.isPrivacyPolicyPresented,
            content: {
                if let url = SettingFlowFeature.privacyPolicyURL {
                    SafariView(url: url)
                        .ignoresSafeArea()
                }
            }
        )
        .alert($store.scope(\.$alert, action: \.alert))
    }

    private func inquiryBody(_ info: AppInfo) -> String {
        String(localized: """
        궁금하신 점이나 불편 사항을 편하게 남겨주세요.
        
        
        
        
        -------------------
        앱 버전: \(info.versionTitle)
        기기: \(info.deviceModel)
        OS 버전: \(info.systemVersion)
        문의 ID: \(info.installationID)
        -------------------
        """)
    }
}
