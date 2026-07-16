<p align="center">
  <img src="packaging/icon-1024.png" width="128" alt="GitSwitch icon">
</p>

<h1 align="center">GitSwitch</h1>

<p align="center">
  A macOS menu bar app to switch between GitHub CLI accounts with one click.
</p>

<p align="center">
  <a href="https://souhaibbenfarhat.github.io/gitswitch"><strong>souhaibbenfarhat.github.io/gitswitch</strong></a>
</p>

---

Working with a personal and a work GitHub account means constantly running
`gh auth switch` in a terminal. GitSwitch puts that toggle in your menu bar:
the active account's avatar is always visible, and switching is one click away.

## Features

- **One-click switching** between every account you're logged into with `gh`
- **Your avatar in the menu bar** — always know which account is active
- **Stays in sync** — watches gh's config, so switches made in a terminal
  (or logins/logouts) show up instantly
- **Contribution graph** — a GitHub-style heatmap for the active account,
  with per-day counts on hover. Refetched every time the popover opens and
  smoothed with a two-strike rule, so it never flickers the way the
  profile-page graph does
- **Native SwiftUI** — tiny footprint, feels like part of macOS
- **Launch at login** toggle built in

## Install

```bash
brew install --cask souhaibbenfarhat/tap/gitswitch
```

Requires macOS 14+ (Apple Silicon) and the [GitHub CLI](https://cli.github.com)
with at least one account: `gh auth login`.

## How it works

GitSwitch reads gh's `hosts.yml` to discover your logged-in accounts and runs
`gh auth switch --hostname <host> --user <login>` when you pick one. Since gh
is typically your git credential helper, switching also changes which account
HTTPS git operations (push/pull/clone) authenticate as. Tokens never leave the
GitHub CLI — GitSwitch doesn't read, store, or transmit them.

## Build from source

```bash
git clone https://github.com/SouhaibBenFarhat/gitswitch.git
cd gitswitch
scripts/build-app.sh          # produces dist/GitSwitch.app
open dist/GitSwitch.app
```

## License

MIT
