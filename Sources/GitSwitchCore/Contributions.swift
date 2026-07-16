import Foundation

public struct ContributionDay: Equatable, Codable {
    /// ISO date string as returned by GitHub, e.g. "2026-07-14".
    public let date: String
    public let count: Int
    /// GitHub's own intensity bucket, 0 (none) … 4 (fourth quartile).
    public let level: Int

    public init(date: String, count: Int, level: Int) {
        self.date = date
        self.count = count
        self.level = level
    }
}

public struct ContributionCalendar: Equatable, Codable {
    public let total: Int
    /// Weeks oldest → newest; each week holds up to 7 days (Sun → Sat).
    public let weeks: [[ContributionDay]]

    public init(total: Int, weeks: [[ContributionDay]]) {
        self.total = total
        self.weeks = weeks
    }

    /// The GraphQL query GitSwitch sends. `$login` is bound per account.
    public static let graphQLQuery = """
    query($login: String!) {
      user(login: $login) {
        contributionsCollection {
          contributionCalendar {
            totalContributions
            weeks {
              contributionDays {
                date
                contributionCount
                contributionLevel
              }
            }
          }
        }
      }
    }
    """

    private static let levelValues: [String: Int] = [
        "NONE": 0,
        "FIRST_QUARTILE": 1,
        "SECOND_QUARTILE": 2,
        "THIRD_QUARTILE": 3,
        "FOURTH_QUARTILE": 4,
    ]

    /// Parses the raw GraphQL response for `graphQLQuery`.
    /// Returns nil when the payload doesn't contain a calendar (errors, missing user, …).
    public static func parse(graphQLResponse data: Data) -> ContributionCalendar? {
        guard
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let dataObj = root["data"] as? [String: Any],
            let user = dataObj["user"] as? [String: Any],
            let collection = user["contributionsCollection"] as? [String: Any],
            let calendar = collection["contributionCalendar"] as? [String: Any],
            let total = calendar["totalContributions"] as? Int,
            let weeksRaw = calendar["weeks"] as? [[String: Any]]
        else { return nil }

        let weeks: [[ContributionDay]] = weeksRaw.map { week in
            let days = week["contributionDays"] as? [[String: Any]] ?? []
            return days.compactMap { day in
                guard
                    let date = day["date"] as? String,
                    let count = day["contributionCount"] as? Int
                else { return nil }
                let levelName = day["contributionLevel"] as? String ?? "NONE"
                return ContributionDay(date: date, count: count, level: levelValues[levelName] ?? 0)
            }
        }

        return ContributionCalendar(total: total, weeks: weeks)
    }
}
