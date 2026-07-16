import XCTest
@testable import GitSwitchCore

final class ContributionSmootherTests: XCTestCase {
    private func calendar(_ total: Int) -> ContributionCalendar {
        ContributionCalendar(
            total: total,
            weeks: [[ContributionDay(date: "2026-07-14", count: total, level: 1)]]
        )
    }

    func testFirstFetchIsDisplayed() {
        var smoother = ContributionSmoother()
        XCTAssertEqual(smoother.ingest(calendar(100)).total, 100)
        XCTAssertEqual(smoother.displayed?.total, 100)
    }

    func testHigherTotalIsAcceptedImmediately() {
        var smoother = ContributionSmoother()
        smoother.ingest(calendar(100))
        XCTAssertEqual(smoother.ingest(calendar(105)).total, 105)
    }

    func testEqualTotalIsAcceptedAndReplacesContent() {
        var smoother = ContributionSmoother()
        smoother.ingest(calendar(100))
        let sameTotalNewDays = ContributionCalendar(
            total: 100,
            weeks: [[ContributionDay(date: "2026-07-15", count: 9, level: 2)]]
        )
        let displayed = smoother.ingest(sameTotalNewDays)
        XCTAssertEqual(displayed, sameTotalNewDays)
    }

    func testSingleLowerFetchIsHeldBack() {
        var smoother = ContributionSmoother()
        smoother.ingest(calendar(100))
        // First strike: a replica lagging behind must not lower the graph.
        XCTAssertEqual(smoother.ingest(calendar(90)).total, 100)
        XCTAssertEqual(smoother.displayed?.total, 100)
    }

    func testSecondConsecutiveLowerFetchIsAccepted() {
        var smoother = ContributionSmoother()
        smoother.ingest(calendar(100))
        smoother.ingest(calendar(90))
        // Second strike: the decrease is persistent, so it's real.
        XCTAssertEqual(smoother.ingest(calendar(90)).total, 90)
        XCTAssertEqual(smoother.displayed?.total, 90)
    }

    func testHigherFetchResetsTheStrike() {
        var smoother = ContributionSmoother()
        smoother.ingest(calendar(100))
        smoother.ingest(calendar(90))    // strike one, held
        smoother.ingest(calendar(110))   // accepted, strike cleared
        XCTAssertEqual(smoother.displayed?.total, 110)
        // A fresh single dip is held again.
        XCTAssertEqual(smoother.ingest(calendar(95)).total, 110)
        XCTAssertEqual(smoother.ingest(calendar(95)).total, 95)
    }

    func testTransientDipNeverShowsThroughARecovery() {
        var smoother = ContributionSmoother()
        smoother.ingest(calendar(100))
        XCTAssertEqual(smoother.ingest(calendar(97)).total, 100)  // lagging replica
        XCTAssertEqual(smoother.ingest(calendar(101)).total, 101) // caught up
    }
}
