import CoreGraphics
@testable import Danogotchi
import Testing

/// 매니페스트(`pet.json`)와 시트 에셋이 어긋나면 화면에 빈 칸이 조용히 렌더된다.
/// 그 불일치를 테스트에서 잡는 게 이 파일의 목적이다.
@MainActor
final class PetSpriteTests {
    private func loadManifest() throws -> PetSpriteSheet {
        try #require(PetSpriteSheet.manifest, "pet.json을 번들에서 읽지 못했다")
    }

    @Test("매니페스트가 번들에서 디코드된다") func manifestDecodesFromBundle() throws {
        let manifest = try loadManifest()

        #expect(manifest.frameWidth > 0)
        #expect(manifest.frameHeight > 0)
        #expect(!manifest.clips.isEmpty)
    }

    @Test("쓰는 클립은 모든 레벨의 시트 격자 안에 들어간다") func usedClipsFitInSheetGridAtEveryLevel() throws {
        let manifest = try loadManifest()

        for clip in PetSpriteClip.allCases {
            let clipInfo = try #require(manifest.clip(clip), "\(clip.rawValue)가 매니페스트에 없다")

            for level in 0...Pet.maxLevel {
                let name = PetType.sprout.sheetName(level: level)
                let sheet = try #require(SpriteSheetLoader.sheet(named: name), "\(name) 로드 실패")

                let rects = manifest.unitRects(
                    of: clipInfo,
                    sheetPixelSize: CGSize(width: sheet.width, height: sheet.height)
                )

                // 격자를 벗어나면 unitRects가 빈 배열을 준다 — 프레임 수가 그대로 나와야 정상이다
                #expect(rects.count == clipInfo.frameCount, "\(name) / \(clip.rawValue) 프레임 수 불일치")
            }
        }
    }

    @Test("유닛 사각형은 한 행을 가로로 훑는다") func unitRectScansOneRowHorizontally() throws {
        let manifest = try loadManifest()
        let clipInfo = try #require(manifest.clip(.idle))
        // 격자 크기는 아트가 쥔다 — 실제 시트에서 읽어야 시트가 바뀔 때 이 테스트까지 깨지지 않는다
        let sheet = try #require(SpriteSheetLoader.sheet(named: PetType.sprout.sheetName(level: 0)))
        let rects = manifest.unitRects(
            of: clipInfo,
            sheetPixelSize: CGSize(width: sheet.width, height: sheet.height)
        )

        #expect(rects.count == clipInfo.frameCount)
        // 같은 클립은 같은 행에 머문다
        #expect(Set(rects.map(\.minY)).count == 1)

        // 프레임 폭만큼 오른쪽으로 한 칸씩 나아간다
        let width = CGFloat(manifest.frameWidth) / CGFloat(sheet.width)
        for (index, rect) in rects.enumerated() {
            #expect(abs(rect.width - width) <= .ulpOfOne)
            #expect(abs(rect.minX - (CGFloat(index) * width)) <= .ulpOfOne)
        }
    }

    @Test("매니페스트가 시트 격자를 벗어나면 아무 프레임도 주지 않는다") func manifestOutsideSheetGridGivesNoFrames() throws {
        let manifest = try loadManifest()
        let clipInfo = try #require(manifest.clip(.sick))

        // 시트가 한 칸짜리인데 클립이 row 2를 가리키는 상황
        let rects = manifest.unitRects(
            of: clipInfo,
            sheetPixelSize: CGSize(width: manifest.frameWidth, height: manifest.frameHeight)
        )

        #expect(rects.isEmpty)
    }

    @Test("쉬는 자세를 여러 번 돌린 뒤 꼬리를 한 번 붙인다") func loopsIdlePoseSeveralTimesThenAppendsTailOnce() throws {
        let manifest = try loadManifest()
        let idle = try #require(manifest.clip(.idle))
        let rest = try #require(idle.restFrames, "idle에 쉬는 구간이 없다")
        let cycle = try #require(idle.cycleSeconds, "idle에 목표 주기가 없다")

        let sheet = try #require(SpriteSheetLoader.sheet(named: PetType.sprout.sheetName(level: 0)))
        let frames = manifest.unitRects(
            of: idle,
            sheetPixelSize: CGSize(width: sheet.width, height: sheet.height)
        )
        let playback = idle.playbackOrder(of: frames)

        // 꼬리는 정확히 한 번, 맨 뒤에만 붙는다 — 깜박임이 두 번 돌면 여기서 깨진다
        let tail = Array(frames.suffix(from: rest))
        #expect(Array(playback.suffix(tail.count)) == tail)

        let head = playback.dropLast(tail.count)
        #expect((head.count % rest) == 0)
        for (index, rect) in head.enumerated() {
            #expect(rect == frames[index % rest], "쉬는 루프 \(index)번째 칸이 어긋났다")
        }

        // 주기는 쉬는 루프 한 바퀴(rest/fps) 단위로만 떨어지므로 목표에 정확히 맞을 수 없다.
        // 그 한 바퀴보다 더 벗어났다면 반올림이 잘못된 것이다.
        let duration = Double(playback.count) / idle.fps
        #expect(abs(duration - cycle) <= Double(rest) / idle.fps)
    }

    @Test("쉬는 구간이 없는 클립은 전 프레임을 그대로 돌린다") func clipWithoutIdleSegmentPlaysAllFrames() throws {
        let manifest = try loadManifest()
        let sleep = try #require(manifest.clip(.sleep))
        let sheet = try #require(SpriteSheetLoader.sheet(named: PetType.sprout.sheetName(level: 0)))
        let frames = manifest.unitRects(
            of: sleep,
            sheetPixelSize: CGSize(width: sheet.width, height: sheet.height)
        )

        #expect(sleep.restFrames == nil)
        #expect(sleep.playbackOrder(of: frames) == frames)
    }

    @Test("사망하면 기분과 무관하게 sleep을 재생한다") func deadPetPlaysSleepRegardlessOfMood() {
        for mood in PetMood.allCases {
            #expect(PetSpriteClip(mood: mood, isDead: true) == .sleep, "\(mood.rawValue)")
        }
    }

    @Test("기분 아홉 종류가 클립 네 종류로 접힌다") func nineMoodsFoldIntoFourClips() {
        let expected: [PetMood: PetSpriteClip] = [
            .happy: .idle,
            .satisfied: .idle,
            .refreshed: .idle,
            .hungry: .sad,
            .thirsty: .sad,
            .bored: .sad,
            .unpleasant: .sad,
            .sad: .sad,
            .depressed: .sick
        ]

        // 기분이 늘어나면 이 표도 같이 늘어나야 한다
        #expect(expected.count == PetMood.allCases.count)

        for mood in PetMood.allCases {
            #expect(PetSpriteClip(mood: mood, isDead: false) == expected[mood], "\(mood.rawValue)")
        }
    }

    /// 깜박임은 `idle` 시퀀스에 접혀 있고 `happy` 행은 아직 없다 — 아트 없이 케이스가 늘면 빈 칸이 렌더된다
    @Test("아트가 없는 클립은 케이스로 두지 않는다") func clipsWithoutArtAreNotCases() {
        #expect(PetSpriteClip(rawValue: "blink") == nil)
        #expect(PetSpriteClip(rawValue: "happy") == nil)
    }
}
