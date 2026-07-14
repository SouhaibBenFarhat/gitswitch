import Foundation

enum GHError: LocalizedError {
    case ghNotFound
    case switchFailed(String)

    var errorDescription: String? {
        switch self {
        case .ghNotFound:
            return "GitHub CLI not found. Install it with: brew install gh"
        case .switchFailed(let message):
            return message.isEmpty ? "gh auth switch failed" : message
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

    static func switchAccount(host: String, login: String) async throws {
        guard let gh = findGH() else { throw GHError.ghNotFound }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: gh)
        process.arguments = ["auth", "switch", "--hostname", host, "--user", login]
        process.standardOutput = Pipe()
        let stderrPipe = Pipe()
        process.standardError = stderrPipe

        try process.run()
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            process.terminationHandler = { _ in continuation.resume() }
        }

        guard process.terminationStatus == 0 else {
            let data = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            let message = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            throw GHError.switchFailed(message)
        }
    }
}
