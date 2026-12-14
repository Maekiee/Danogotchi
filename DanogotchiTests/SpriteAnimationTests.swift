import CoreGraphics
@testable import Danogotchi
import Foundation
import Testing

/// UIKit `CALayer` 애니메이션으로 확인하던 재생 규칙을 순수 함수로 확인한다
struct SpriteAnimationTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1000)

    /// 칸 경계의 부동소수 오차를 피하려고 칸 한가운데 시각을 쓴다
    private func middle(ofStep step: Int, fps: Double) -> Date {
        start.addingTimeInterval((Double(step) + 0.5) / fps)
    }

    @Test("펫 애니메이션은 재생 순서를 칸 단위로 끊어 무한 반복한다") func petAnimationStepsByCellAndRepeatsForever() throws {
        let manifest = try #require(PetSpriteSheet.manifest, "pet.json을 번들에서 읽지 못했다")
        let idle = try #require(manifest.clip(.idle))
        // 재생 길이는 시트 칸 수가 아니라 playbackOrder가 늘려놓은 순서를 따른다
        let playback = idle.playbackOrder(of: (0..<idle.frameCount).map { CGRect(x: $0, y: 0, width: 1, height: 1) })
        let animation = SpriteAnimation(key: "idle", startedAt: start)
        #expect(idle.loop)

        for step in 0..<(playback.count * 2 + 1) {
            let index = animation.frameIndex(
                at: middle(ofStep: step, fps: idle.fps), frameCount: playback.count, fps: idle.fps, loops: idle.loop
            )
            #expect(index == step % playback.count, "\(step)번째 칸")
        }
    }

    @Test("날씨 애니메이션은 4칸을 1초에 한 바퀴 돌고 무한 반복한다") func weatherAnimationStepsByCellAndRepeatsForever() throws {
        let manifest = try #require(WeatherSpriteSheet.manifest, "weather.json을 번들에서 읽지 못했다")
        let rain = try #require(manifest.clip(.rain))
        let animation = SpriteAnimation(key: "rain", startedAt: start)

        let indexes = [0.1, 0.3, 0.6, 0.9, 1.1, 2.3].map {
            animation.frameIndex(
                at: start.addingTimeInterval($0), frameCount: rain.frameCount, fps: rain.fps, loops: rain.loop
            )
        }
        #expect(indexes == [0, 1, 2, 3, 0, 1])
    }

    @Test("칸이 하나뿐인 정지 렌더는 시간이 지나도 그 칸에 머문다") func stillRenderStaysOnGivenCell() {
        let animation = SpriteAnimation(key: "idle", startedAt: start)

        for seconds in [0, 0.5, 10, 1000] {
            #expect(animation.frameIndex(at: start.addingTimeInterval(seconds), frameCount: 1, fps: 0, loops: false) == 0)
        }
    }

    @Test("반복하지 않는 클립은 마지막 칸에 머문다") func nonLoopingClipStaysOnLastCell() {
        let animation = SpriteAnimation(key: "once", startedAt: start)

        #expect(animation.frameIndex(at: middle(ofStep: 2, fps: 4), frameCount: 4, fps: 4, loops: false) == 2)
        #expect(animation.frameIndex(at: middle(ofStep: 9, fps: 4), frameCount: 4, fps: 4, loops: false) == 3)
    }

    @Test("같은 상태로 다시 렌더하면 시작 시각을 유지한다", arguments: ["dragon_0/idle", "snow"])
    func renderingSameStateDoesNotRestartAnimation(key: String) {
        let animation = SpriteAnimation(key: key, startedAt: start)

        // 돌보기 탭·화면 재진입마다 다시 그린다 — 매번 새로 시작하면 클립이 처음으로 튄다
        #expect(animation.updated(key: key, now: start.addingTimeInterval(3)) == animation)
    }

    @Test("클립이나 날씨가 바뀌면 그 시각부터 다시 재생한다", arguments: [("dragon_0/idle", "dragon_0/sick"), ("snow", "clear")])
    func changingStateRestartsAnimation(from: String, to: String) {
        let later = start.addingTimeInterval(3)
        let changed = SpriteAnimation(key: from, startedAt: start).updated(key: to, now: later)

        #expect(changed == SpriteAnimation(key: to, startedAt: later))
        #expect(changed.frameIndex(at: later, frameCount: 4, fps: 4, loops: true) == 0)
    }
}
