import AppKit
import SwiftUI

@MainActor
final class AccountStore: ObservableObject {
    @Published private(set) var accounts: [GHAccount] = []
    @Published private(set) var avatars: [String: NSImage] = [:]
    @Published private(set) var switchingLogin: String?
    @Published var errorMessage: String?

    /// Called whenever the active account (or its avatar) changes,
    /// so the menu bar icon can update.
    var onActiveChanged: ((GHAccount?) -> Void)?

    private var watcher: DispatchSourceFileSystemObject?

    var activeAccount: GHAccount? { accounts.first(where: { $0.isActive }) }

    func start() {
        reload()
        watchConfigDir()
    }

    func reload() {
        let loaded = GHConfig.loadAccounts()
        if loaded != accounts {
            withAnimation(.snappy(duration: 0.25)) { accounts = loaded }
        }
        onActiveChanged?(activeAccount)
        for account in accounts { loadAvatarIfNeeded(account.login) }
    }

    func switchTo(_ account: GHAccount) {
        guard switchingLogin == nil, !account.isActive else { return }
        switchingLogin = account.login
        errorMessage = nil

        Task {
            do {
                try await GHClient.switchAccount(host: account.host, login: account.login)
            } catch {
                errorMessage = error.localizedDescription
            }
            switchingLogin = nil
            reload()
        }
    }

    private func loadAvatarIfNeeded(_ login: String) {
        guard avatars[login] == nil else { return }
        Task {
            guard let image = await AvatarLoader.shared.avatar(for: login) else { return }
            avatars[login] = image
            if activeAccount?.login == login {
                onActiveChanged?(activeAccount)
            }
        }
    }

    /// Watch gh's config directory so switches made in a terminal
    /// (`gh auth switch`, `gh auth login`, …) show up immediately.
    private func watchConfigDir() {
        let fd = open(GHConfig.configDir.path, O_EVTONLY)
        guard fd >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .delete, .attrib],
            queue: .main
        )
        source.setEventHandler { [weak self] in self?.reload() }
        source.setCancelHandler { close(fd) }
        source.resume()
        watcher = source
    }
}
