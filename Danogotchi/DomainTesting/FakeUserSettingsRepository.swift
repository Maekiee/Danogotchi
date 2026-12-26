#if DEBUG
    import ConcurrencyExtras
    import Domain
    import Foundation

    /// 메모리에 저장하고 테마 파일명 변경을 스트림으로 보내는 설정 저장소
    final class FakeUserSettingsRepository: UserSettingsRepository {
        private struct Values {
            var themeUrl: String?
            var themeImageFileName: String?
            var isStudyReminderEnabled = true
            var appearanceMode = AppearanceMode.system
            var willPublishFileName: (@Sendable (String?) -> Void)?
            var continuations: [UUID: AsyncStream<String?>.Continuation] = [:]
        }

        private let values = LockIsolated(Values())

        var currentThemeUrl: String? {
            get { values.themeUrl }
            set { values.withValue { $0.themeUrl = newValue } }
        }

        var willPublishFileName: (@Sendable (String?) -> Void)? {
            get { values.willPublishFileName }
            set { values.withValue { $0.willPublishFileName = newValue } }
        }

        var currentThemeImageFileName: String? {
            get { values.themeImageFileName }
            set {
                values.withValue {
                    $0.themeImageFileName = newValue
                    $0.willPublishFileName?(newValue)
                    for continuation in $0.continuations.values {
                        continuation.yield(newValue)
                    }
                }
            }
        }

        var isStudyReminderEnabled: Bool {
            get { values.isStudyReminderEnabled }
            set { values.withValue { $0.isStudyReminderEnabled = newValue } }
        }

        var appearanceMode: AppearanceMode {
            get { values.appearanceMode }
            set { values.withValue { $0.appearanceMode = newValue } }
        }

        var themeImageFileNameChanges: AsyncStream<String?> {
            let id = UUID()
            let (stream, continuation) = AsyncStream.makeStream(of: String?.self, bufferingPolicy: .bufferingNewest(1))
            values.withValue {
                $0.continuations[id] = continuation
                continuation.yield($0.themeImageFileName)
            }
            continuation.onTermination = { [values] _ in
                values.withValue { $0.continuations[id] = nil }
            }
            return stream
        }
    }
#endif
