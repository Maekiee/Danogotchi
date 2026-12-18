import SwiftUI

/// 카드를 세로로 한 장씩 끝없이 넘긴다. 3벌을 이어 두고, 가장자리 벌에서 멈추면 같은 카드의 가운데 벌로 옮긴다
struct WordCardPager<ID: Hashable, Card: View>: View {
    /// 바뀌면 가운데 벌의 첫 카드로 돌아간다
    let ids: [ID]
    /// 카드 순번을 받아 한 화면을 채울 내용을 만든다
    @ContentBuilder let card: (Int) -> Card

    @State private var position: Int?
    @State private var settleTask: Task<Void, Never>?

    private var count: Int { ids.count }
    /// 한 장이면 넘기지 않는다
    private var isLooping: Bool { count > 1 }
    private var middleStart: Int { isLooping ? count : 0 }

    var body: some View {
        ScrollView(.vertical) {
            LazyVStack(spacing: 0) {
                // swiftlint:disable:next swiftui_index_identity - 같은 카드를 3벌 이어 붙여 자리가 곧 식별자
                ForEach(0..<(isLooping ? count * 3 : count), id: \.self) { page in
                    card(page % count)
                        .containerRelativeFrame([.horizontal, .vertical])
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $position)
        .scrollIndicators(.hidden)
        .scrollDisabled(!isLooping)
        .ignoresSafeArea()
        .modifier(ScrollIdleModifier(onIdle: recenter))
        .onChange(of: ids, initial: true) { position = middleStart }
        .onChange(of: position) {
            if #unavailable(iOS 18.0) { recenterAfterSettling() }
        }
    }

    /// 가장자리 벌에 있으면 같은 카드의 가운데 벌로 애니메이션 없이 이동
    private func recenter() {
        guard isLooping, let page = position, page < middleStart || page >= middleStart + count else { return }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { position = page % count + middleStart }
    }

    /// iOS 17에는 스크롤이 멈춘 때를 알리는 API가 없어, 위치가 0.35초 동안 그대로면 멈춘 것으로 본다
    private func recenterAfterSettling() {
        settleTask?.cancel()
        settleTask = Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            recenter()
        }
    }
}

private struct ScrollIdleModifier: ViewModifier {
    let onIdle: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollPhaseChange { _, phase in
                if phase == .idle { onIdle() }
            }
        } else {
            content
        }
    }
}
