@testable import Danogotchi
import Foundation
import Testing

let travelA1 = VocabBookKey(topic: .travel, level: .a1)
let businessA1 = VocabBookKey(topic: .business, level: .a1)
let lifeA1 = VocabBookKey(topic: .life, level: .a1)

/// 서버가 내려주는 형태의 단어 — 대역에 담아 두면 몇 번을 받아도 id가 같다
func makeServerVocabs(_ key: VocabBookKey, words: [String]) -> [Vocab] {
    words.enumerated().map { index, word in
        Vocab(id: UUID(), word: word, meaning: "\(word) 뜻", bookType: key.topic, level: key.level,
              partOfSpeech: .noun, sourceWordId: nil, createAt: testBase.addingTimeInterval(Double(index)))
    }
}

/// VM이 Task로 돌린 비동기 작업이 끝나 조건이 참이 될 때까지 메인 액터에서 기다린다
@MainActor
func waitUntil(timeout: TimeInterval = 2, sourceLocation: SourceLocation = #_sourceLocation,
               _ condition: () -> Bool) async {
    let deadline = Date().addingTimeInterval(timeout)
    while !condition() {
        guard Date() < deadline else {
            Issue.record("조건을 기다리다 시간 초과", sourceLocation: sourceLocation)
            return
        }
        try? await Task.sleep(nanoseconds: 10_000_000)
    }
}
