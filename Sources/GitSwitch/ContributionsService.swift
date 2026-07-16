import Foundation
import GitSwitchCore

/// Fetches per-account contribution calendars from GitHub's GraphQL API.
///
/// Uses `gh auth token --user <login>` so each account's calendar (including
/// private contributions) comes from its own token — GitSwitch never stores
/// tokens; they flow from gh's keyring into a child process environment only.
enum ContributionsService {
    static func fetch(host: String, login: String) async throws -> ContributionCalendar {
        let tokenData = try await GHClient.run(["auth", "token", "--hostname", host, "--user", login])
        let token = String(data: tokenData, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        var arguments = ["api", "graphql",
                         "-f", "query=\(ContributionCalendar.graphQLQuery)",
                         "-F", "login=\(login)"]
        if host != "github.com" {
            arguments.insert(contentsOf: ["--hostname", host], at: 2)
        }

        var environment: [String: String] = [:]
        if !token.isEmpty {
            environment["GH_TOKEN"] = token
            environment["GH_ENTERPRISE_TOKEN"] = token
        }

        let data = try await GHClient.run(arguments, extraEnvironment: environment)
        guard let calendar = ContributionCalendar.parse(graphQLResponse: data) else {
            throw GHError.commandFailed("Could not parse the contributions response")
        }
        return calendar
    }

    // MARK: Disk cache (so the graph appears instantly on launch)

    private static var cacheDir: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("GitSwitch", isDirectory: true)
    }

    private static func cacheFile(for login: String) -> URL {
        cacheDir.appendingPathComponent("contributions-\(login).json")
    }

    static func cachedCalendar(for login: String) -> ContributionCalendar? {
        guard let data = try? Data(contentsOf: cacheFile(for: login)) else { return nil }
        return try? JSONDecoder().decode(ContributionCalendar.self, from: data)
    }

    static func cache(_ calendar: ContributionCalendar, for login: String) {
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
        guard let data = try? JSONEncoder().encode(calendar) else { return }
        try? data.write(to: cacheFile(for: login))
    }
}
