import XCTest
@testable import GitSwitchCore

final class ContributionCalendarTests: XCTestCase {
    func testParsesGraphQLResponse() throws {
        let json = """
        {
          "data": {
            "user": {
              "contributionsCollection": {
                "contributionCalendar": {
                  "totalContributions": 123,
                  "weeks": [
                    {
                      "contributionDays": [
                        {"date": "2026-07-06", "contributionCount": 0, "contributionLevel": "NONE"},
                        {"date": "2026-07-07", "contributionCount": 3, "contributionLevel": "FIRST_QUARTILE"}
                      ]
                    },
                    {
                      "contributionDays": [
                        {"date": "2026-07-13", "contributionCount": 12, "contributionLevel": "FOURTH_QUARTILE"}
                      ]
                    }
                  ]
                }
              }
            }
          }
        }
        """
        let calendar = try XCTUnwrap(ContributionCalendar.parse(graphQLResponse: Data(json.utf8)))

        XCTAssertEqual(calendar.total, 123)
        XCTAssertEqual(calendar.weeks.count, 2)
        XCTAssertEqual(calendar.weeks[0].count, 2)
        XCTAssertEqual(calendar.weeks[0][0], ContributionDay(date: "2026-07-06", count: 0, level: 0))
        XCTAssertEqual(calendar.weeks[0][1], ContributionDay(date: "2026-07-07", count: 3, level: 1))
        XCTAssertEqual(calendar.weeks[1][0], ContributionDay(date: "2026-07-13", count: 12, level: 4))
    }

    func testUnknownLevelFallsBackToZero() throws {
        let json = """
        {"data":{"user":{"contributionsCollection":{"contributionCalendar":{
          "totalContributions": 1,
          "weeks": [{"contributionDays": [{"date": "2026-01-01", "contributionCount": 1, "contributionLevel": "SOMETHING_NEW"}]}]
        }}}}}
        """
        let calendar = try XCTUnwrap(ContributionCalendar.parse(graphQLResponse: Data(json.utf8)))
        XCTAssertEqual(calendar.weeks[0][0].level, 0)
    }

    func testMalformedResponsesReturnNil() {
        XCTAssertNil(ContributionCalendar.parse(graphQLResponse: Data()))
        XCTAssertNil(ContributionCalendar.parse(graphQLResponse: Data("{}".utf8)))
        XCTAssertNil(ContributionCalendar.parse(graphQLResponse: Data("not json".utf8)))
        // GraphQL error payload (e.g. unknown login) has no data.user.
        let errorPayload = """
        {"data": {"user": null}, "errors": [{"message": "Could not resolve to a User"}]}
        """
        XCTAssertNil(ContributionCalendar.parse(graphQLResponse: Data(errorPayload.utf8)))
    }

    func testRoundTripsThroughCodable() throws {
        let original = ContributionCalendar(
            total: 42,
            weeks: [[ContributionDay(date: "2026-07-14", count: 6, level: 3)]]
        )
        let decoded = try JSONDecoder().decode(
            ContributionCalendar.self,
            from: JSONEncoder().encode(original)
        )
        XCTAssertEqual(decoded, original)
    }
}
