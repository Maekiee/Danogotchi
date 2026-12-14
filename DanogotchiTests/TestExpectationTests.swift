import Testing

struct TestExpectationTests {
    @Test func fulfilledInTimePasses() async {
        let expectation = TestExpectation(description: "done")
        Task { expectation.fulfill() }
        await fulfillment(of: [expectation], timeout: 2)
    }

    @Test func unfulfilledRecordsIssue() async {
        let expectation = TestExpectation(description: "never")
        await withKnownIssue { await fulfillment(of: [expectation], timeout: 0.05) }
    }

    @Test func unfulfilledInvertedPasses() async {
        let expectation = TestExpectation(description: "must not happen")
        expectation.isInverted = true
        await fulfillment(of: [expectation], timeout: 0.05)
    }

    @Test func fulfilledInvertedRecordsIssue() async {
        let expectation = TestExpectation(description: "must not happen")
        expectation.isInverted = true
        expectation.fulfill()
        await withKnownIssue { await fulfillment(of: [expectation], timeout: 0.05) }
    }

    @Test func fewerThanExpectedCountRecordsIssue() async {
        let expectation = TestExpectation(description: "twice")
        expectation.expectedFulfillmentCount = 2
        expectation.fulfill()
        await withKnownIssue { await fulfillment(of: [expectation], timeout: 0.05) }
    }

    @Test func overFulfillRecordsIssueUnlessAllowed() async {
        let strict = TestExpectation(description: "once")
        strict.fulfill()
        strict.fulfill()
        await withKnownIssue { await fulfillment(of: [strict], timeout: 0.05) }

        let lenient = TestExpectation(description: "at least once")
        lenient.assertForOverFulfill = false
        lenient.fulfill()
        lenient.fulfill()
        await fulfillment(of: [lenient], timeout: 0.05)
    }
}
