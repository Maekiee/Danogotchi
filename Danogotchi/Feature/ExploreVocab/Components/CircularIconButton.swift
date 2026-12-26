import DesignSystem
import SwiftUI

/// 사진 위에 올리는 지름 48의 둥근 아이콘 버튼, title은 음성 안내용 이름
struct CircularIconButton: View {
    private enum Icon {
        case symbol(String)
        case asset(String)
    }

    private static let diameter = AppSpacing.space24 * 2

    private let title: String
    private let icon: Icon
    private let action: () -> Void

    init(_ title: String, systemName: String, action: @escaping () -> Void) {
        self.title = title
        icon = .symbol(systemName)
        self.action = action
    }

    init(_ title: String, assetNamed name: String, action: @escaping () -> Void) {
        self.title = title
        icon = .asset(name)
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Group {
                switch icon {
                case let .symbol(name):
                    Image(systemName: name)
                        .font(.system(size: 20, weight: .medium))
                        .accessibilityHidden(true)

                case let .asset(name):
                    Image(decorative: name)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(height: AppSpacing.space32)
                }
            }
            .foregroundStyle(AppColor.white)
            .frame(width: Self.diameter, height: Self.diameter)
            .background(AppColor.black.opacity(0.25), in: Circle())
            .background {
                Circle()
                    .fill(.regularMaterial)
                    .environment(\.colorScheme, .dark)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

#if DEBUG
    #Preview("CircularIconButton") {
        HStack(spacing: AppSpacing.space16) {
            CircularIconButton("설정", systemName: "gearshape") {}
            CircularIconButton("캘린더", systemName: "calendar") {}
            CircularIconButton("캐릭터", assetNamed: "pet-icon") {}
        }
        .padding(AppSpacing.space32)
        .background(LinearGradient(colors: [.orange, .pink, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing))
    }
#endif
