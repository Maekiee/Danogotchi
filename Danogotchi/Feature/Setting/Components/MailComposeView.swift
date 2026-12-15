import MessageUI
import SwiftUI

/// 메일 작성 화면. 메일을 보낼 수 있을 때만 띄운다
struct MailComposeView: UIViewControllerRepresentable {
    let recipient: String
    let subject: String
    let messageBody: String
    /// 보냈으면 true, 전송 실패면 오류
    let onFinish: (Result<Bool, Error>) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        composer.setToRecipients([recipient])
        composer.setSubject(subject)
        composer.setMessageBody(messageBody, isHTML: false)
        return composer
    }

    func updateUIViewController(_: MFMailComposeViewController, context _: Context) {}

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        private let onFinish: (Result<Bool, Error>) -> Void

        init(onFinish: @escaping (Result<Bool, Error>) -> Void) {
            self.onFinish = onFinish
        }

        func mailComposeController(
            _: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            if result == .failed, let error {
                onFinish(.failure(error))
            } else {
                onFinish(.success(result == .sent))
            }
        }
    }
}
