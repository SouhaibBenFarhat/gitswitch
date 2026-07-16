import SwiftUI
import GitSwitchCore

struct PopoverView: View {
    @ObservedObject var store: AccountStore
    @State private var launchAtLogin = LaunchAtLogin.isEnabled

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, 10)

            if store.accounts.isEmpty {
                emptyState
            } else {
                accountList
            }

            if let active = store.activeAccount, let calendar = store.calendars[active.login] {
                Divider()
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                ContributionGraphView(calendar: calendar)
                    .padding(.horizontal, 14)
                    .padding(.top, 10)
            }

            if let error = store.errorMessage {
                errorBanner(error)
            }

            Divider()
                .padding(.top, 6)

            footer
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
        }
        .frame(width: 320)
    }

    private var header: some View {
        HStack(spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.35, green: 0.32, blue: 0.98),
                                     Color(red: 0.58, green: 0.29, blue: 0.93)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 28, height: 28)
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text("GitSwitch")
                    .font(.system(size: 13, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    private var subtitle: String {
        if let active = store.activeAccount {
            return "Signed in as \(active.login)"
        }
        return "GitHub account switcher"
    }

    private var accountList: some View {
        VStack(spacing: 2) {
            ForEach(store.accounts) { account in
                AccountRow(
                    account: account,
                    avatar: store.avatars[account.login],
                    isSwitching: store.switchingLogin == account.login,
                    isDisabled: store.switchingLogin != nil
                ) {
                    store.switchTo(account)
                }
            }
        }
        .padding(.horizontal, 6)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(.tertiary)
            Text("No GitHub accounts found")
                .font(.system(size: 12, weight: .medium))
            Text("Sign in with the GitHub CLI first:")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Text("gh auth login")
                .font(.system(size: 11, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 5))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 11))
                .foregroundStyle(.yellow)
            Text(message)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }

    private var footer: some View {
        HStack {
            if LaunchAtLogin.isAvailable {
                Toggle(isOn: $launchAtLogin) {
                    Text("Launch at login")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
                .toggleStyle(.switch)
                .controlSize(.mini)
                .onChange(of: launchAtLogin) { _, newValue in
                    LaunchAtLogin.set(newValue)
                }
            }
            Spacer()
            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Quit GitSwitch")
        }
    }
}

private struct AccountRow: View {
    let account: GHAccount
    let avatar: NSImage?
    let isSwitching: Bool
    let isDisabled: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                avatarView
                VStack(alignment: .leading, spacing: 1) {
                    Text(account.login)
                        .font(.system(size: 13, weight: account.isActive ? .semibold : .regular))
                        .foregroundStyle(.primary)
                    Text(account.host)
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                }
                Spacer()
                trailingView
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isHovering && !account.isActive && !isDisabled
                          ? Color.primary.opacity(0.06)
                          : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled || account.isActive)
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovering)
    }

    private var avatarView: some View {
        ZStack {
            if let avatar {
                Image(nsImage: avatar)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Circle().fill(.quaternary)
                Image(systemName: "person.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(width: 30, height: 30)
        .clipShape(Circle())
        .overlay(
            Circle().strokeBorder(
                account.isActive ? Color.green.opacity(0.8) : Color.primary.opacity(0.1),
                lineWidth: account.isActive ? 1.5 : 0.5
            )
        )
    }

    @ViewBuilder
    private var trailingView: some View {
        if isSwitching {
            ProgressView()
                .controlSize(.small)
        } else if account.isActive {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 14))
                .foregroundStyle(.green)
                .transition(.scale.combined(with: .opacity))
        }
    }
}
