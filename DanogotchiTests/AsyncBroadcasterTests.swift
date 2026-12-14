@testable import Danogotchi
import Foundation
import Testing

final class AsyncBroadcasterTests {
    @Test("모든 구독자가 같은 값을 받는다") func allSubscribersReceiveSameValues() async {
        let broadcaster = AsyncBroadcaster<Int>()
        var first = broadcaster.stream().makeAsyncIterator()
        var second = broadcaster.stream().makeAsyncIterator()

        broadcaster.send(1)

        let firstValue = await first.next()
        let secondValue = await second.next()
        #expect(firstValue == 1)
        #expect(secondValue == 1)
    }

    @Test("current를 주면 구독 직후 현재 값을 먼저 받는다") func subscriberGetsCurrentValueFirstWhenGiven() async {
        let broadcaster = AsyncBroadcaster<Int>()
        var values = broadcaster.stream(current: { 7 }).makeAsyncIterator()

        let initial = await values.next()
        broadcaster.send(8)
        let next = await values.next()

        #expect(initial == 7)
        #expect(next == 8)
    }

    @Test("종료한 구독은 값을 받지 않고 나머지는 계속 받는다") func finishedSubscriptionStopsWhileOthersContinue() async {
        let broadcaster = AsyncBroadcaster<Int>()
        var kept = broadcaster.stream().makeAsyncIterator()
        let dropped = broadcaster.stream()
        let consumer = Task {
            var count = 0
            for await _ in dropped { count += 1 }
            return count
        }
        consumer.cancel()
        let droppedCount = await consumer.value

        broadcaster.send(1)

        let keptValue = await kept.next()
        #expect(droppedCount == 0)
        #expect(keptValue == 1)
    }

    @Test("읽지 않은 값은 마지막 하나만 남긴다") func keepsOnlyLatestUnreadValue() async {
        let broadcaster = AsyncBroadcaster<Int>()
        var values = broadcaster.stream().makeAsyncIterator()

        broadcaster.send(1)
        broadcaster.send(2)
        broadcaster.send(3)

        let latest = await values.next()
        #expect(latest == 3)
    }
}
