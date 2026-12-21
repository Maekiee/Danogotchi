import Foundation

/// 스프라이트 재생 규칙 (순수 계산). 어떤 클립을 언제부터 재생하는지 가진다
struct SpriteAnimation: Equatable {
    let key: String
    let startedAt: Date

    /// 같은 클립이면 시작 시각을 유지하고, 바뀌면 그 시각부터 다시 재생한다
    func updated(key: String, now: Date) -> Self {
        key == self.key ? self : Self(key: key, startedAt: now)
    }

    /// 그 시각에 보여 줄 칸 번호. 칸 단위로 끊어 넘기고, 반복하지 않으면 마지막 칸에 머문다
    func frameIndex(at date: Date, frameCount: Int, fps: Double, loops: Bool) -> Int {
        guard frameCount > 1, fps > 0 else { return 0 }
        let step = Int(max(0, date.timeIntervalSince(startedAt)) * fps)
        return loops ? step % frameCount : min(step, frameCount - 1)
    }
}
