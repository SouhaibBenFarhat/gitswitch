import Foundation

enum GHError: LocalizedError {
    case ghNotFound
    case commandFailed(String)

    var errorDescription: String? {
        switch self {
        case .ghNotFound:
            return "GitHub CLI not found. Install it with: brew install gh"
        case .commandFailed(let message):
            return message.isEmpty ? "gh command failed" : message
        }
    }
}

enum GHClient {
    static func findGH() -> String? {
        let candidates = [
            "/opt/homebrew/bin/gh",
            "/usr/local/bin/gh",
            "/usr/bin/gh",
        ]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    /// Runs `gh` with the given arguments and returns its stdout.
    /// Extra environment entries are merged over the inherited environment
    /// (used to pass per-account tokens without ever writing them anywhere).
    @discardableResult
    static func run(_ arguments: [String], extraEnvironment: [String: String] = [:]) async throws -> Data {
        guard let gh = findGH() else { throw GHError.ghNotFound }

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: gh)
                process.arguments = arguments
                if !extraEnvironment.isEmpty {
                    var environment = ProcessInfo.processInfo.environment
                    for (key, value) in extraEnvironment { environment[key] = value }
                    process.environment = environment
                }

                let stdout = Pipe()
                let stderr = Pipe()
                process.standardOutput = stdout
                process.standardError = stderr

                do {
                    try process.run()
                } catch {
                    continuation.resume(throwing: error)
                    return
                }

                let outData = stdout.fileHandleForReading.readDataToEndOfFile()
                let errData = stderr.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()

                if process.terminationStatus == 0 {
                    continuation.resume(returning: outData)
                } else {
                    let message = String(data: errData, encoding: .utf8)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    continuation.resume(throwing: GHError.commandFailed(message))
                }
            }
        }
    }

    static func switchAccount(host: String, login: String) async throws {
        try await run(["auth", "switch", "--hostname", host, "--user", login])
    }
}
