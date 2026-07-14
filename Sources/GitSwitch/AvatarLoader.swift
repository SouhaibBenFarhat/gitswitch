import AppKit

/// Fetches GitHub avatars, with an in-memory and on-disk cache so the
/// menu bar icon appears instantly on later launches (and offline).
final class AvatarLoader {
    static let shared = AvatarLoader()

    private var memoryCache: [String: NSImage] = [:]
    private let lock = NSLock()

    private var cacheDir: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("GitSwitch", isDirectory: true)
    }

    func avatar(for login: String) async -> NSImage? {
        lock.lock()
        let cached = memoryCache[login]
        lock.unlock()
        if let cached { return cached }

        let diskFile = cacheDir.appendingPathComponent("\(login).png")
        if let image = NSImage(contentsOf: diskFile) {
            store(image, for: login)
            refreshInBackground(login: login, diskFile: diskFile)
            return image
        }

        return await fetch(login: login, diskFile: diskFile)
    }

    private func fetch(login: String, diskFile: URL) async -> NSImage? {
        guard let encoded = login.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://github.com/\(encoded).png?size=240"),
              let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let image = NSImage(data: data)
        else { return nil }

        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
        try? data.write(to: diskFile)
        store(image, for: login)
        return image
    }

    private func refreshInBackground(login: String, diskFile: URL) {
        Task.detached(priority: .utility) { [weak self] in
            _ = await self?.fetch(login: login, diskFile: diskFile)
        }
    }

    private func store(_ image: NSImage, for login: String) {
        lock.lock()
        memoryCache[login] = image
        lock.unlock()
    }
}
