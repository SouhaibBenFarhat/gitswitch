import Foundation

public struct GHAccount: Identifiable, Equatable {
    public let host: String
    public let login: String
    public var isActive: Bool

    public var id: String { "\(host)/\(login)" }

    public init(host: String, login: String, isActive: Bool) {
        self.host = host
        self.login = login
        self.isActive = isActive
    }
}

/// Reads the GitHub CLI's config to discover logged-in accounts.
/// gh stores account state in hosts.yml even when tokens live in the keyring.
public enum GHConfig {
    public static var configDir: URL {
        let env = ProcessInfo.processInfo.environment
        if let custom = env["GH_CONFIG_DIR"], !custom.isEmpty {
            return URL(fileURLWithPath: custom)
        }
        if let xdg = env["XDG_CONFIG_HOME"], !xdg.isEmpty {
            return URL(fileURLWithPath: xdg).appendingPathComponent("gh")
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/gh")
    }

    public static var hostsFile: URL { configDir.appendingPathComponent("hosts.yml") }

    public static func loadAccounts() -> [GHAccount] {
        guard let yaml = try? String(contentsOf: hostsFile, encoding: .utf8) else { return [] }
        return parse(yaml: yaml)
    }

    /// Minimal indentation-based parser for gh's hosts.yml. The file's shape is:
    ///
    ///     github.com:
    ///         git_protocol: https
    ///         users:
    ///             alice:
    ///             bob:
    ///                 git_protocol: ssh
    ///         user: alice
    public static func parse(yaml: String) -> [GHAccount] {
        var hostOrder: [String] = []
        var usersByHost: [String: [String]] = [:]
        var activeByHost: [String: String] = [:]

        var currentHost: String?
        var inUsers = false
        var usersIndent = -1
        var userEntryIndent = -1

        for rawLine in yaml.components(separatedBy: .newlines) {
            let line = rawLine.replacingOccurrences(of: "\t", with: "    ")
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty, !trimmed.hasPrefix("#") else { continue }
            let indent = line.prefix(while: { $0 == " " }).count

            if indent == 0 {
                inUsers = false
                if trimmed.hasSuffix(":") {
                    let host = String(trimmed.dropLast())
                    currentHost = host
                    hostOrder.append(host)
                } else {
                    currentHost = nil
                }
                continue
            }

            guard let host = currentHost else { continue }

            if inUsers {
                if indent > usersIndent {
                    if userEntryIndent < 0 { userEntryIndent = indent }
                    // Keys exactly one level under `users:` are logins;
                    // anything deeper is per-user settings.
                    if indent == userEntryIndent, trimmed.hasSuffix(":") {
                        let login = String(trimmed.dropLast())
                        if !login.isEmpty { usersByHost[host, default: []].append(login) }
                    }
                    continue
                }
                inUsers = false
            }

            if trimmed == "users:" {
                inUsers = true
                usersIndent = indent
                userEntryIndent = -1
                continue
            }
            if trimmed.hasPrefix("user:") {
                let value = trimmed.dropFirst("user:".count).trimmingCharacters(in: .whitespaces)
                if !value.isEmpty { activeByHost[host] = value }
            }
        }

        return hostOrder.flatMap { host in
            (usersByHost[host] ?? []).map { login in
                GHAccount(host: host, login: login, isActive: activeByHost[host] == login)
            }
        }
    }
}
