import AppKit
import SwiftUI
import GitSwitchCore

@MainActor
final class AccountStore: ObservableObject {
    @Published private(set) var accounts: [GHAccount] = []
    @Published private(set) var avatars: [String: NSImage] = [:]
    @Published private(set) var calendars: [String: ContributionCalendar] = [:]
    @Published private(set) var switchingLogin: String?
    @Published var errorMessage: String?

    /// Called whenever the active account (or its avatar) changes,
    /// so the menu bar icon can update.
    var onActiveChanged: ((GHAccount?) -> Void)?

    private var watcher: DispatchSourceFileSystemObject?
    private var smoothers: [String: ContributionSmoother] = [:]
    private var contributionsInFlight: Set<String> = []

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
        refreshContributions()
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

    /// Refreshes the active account's contribution calendar. Runs on every
    /// reload — i.e. app start, popover open, and account switches — and
    /// feeds fetches through a two-strike smoother so GitHub's eventually
    /// consistent counts never make the graph flicker up and down.
    func refreshContributions() {
        guard let account = activeAccount else { return }
        let login = account.login
        let host = account.host

        if calendars[login] == nil, let cached = ContributionsService.cachedCalendar(for: login) {
            var smoother = smoothers[login] ?? ContributionSmoother()
            calendars[login] = smoother.ingest(cached)
            smoothers[login] = smoother
        }

        guard !contributionsInFlight.contains(login) else { return }
        contributionsInFlight.insert(login)

        Task {
            defer { contributionsInFlight.remove(login) }
            guard let fetched = try? await ContributionsService.fetch(host: host, login: login) else { return }
            var smoother = smoothers[login] ?? ContributionSmoother()
            let displayed = smoother.ingest(fetched)
            smoothers[login] = smoother
            calendars[login] = displayed
            ContributionsService.cache(displayed, for: login)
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
