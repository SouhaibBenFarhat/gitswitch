import AppKit
import SwiftUI
import GitSwitchCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private let store = AccountStore()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = MenuBarIcon.fallback()
            button.target = self
            button.action = #selector(togglePopover)
        }

        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(rootView: PopoverView(store: store))

        store.onActiveChanged = { [weak self] account in
            self?.updateStatusIcon(for: account)
        }
        store.start()
    }

    private func updateStatusIcon(for account: GHAccount?) {
        guard let button = statusItem.button else { return }
        if let account, let avatar = store.avatars[account.login] {
            button.image = MenuBarIcon.circularAvatar(avatar)
        } else {
            button.image = MenuBarIcon.fallback()
        }
        button.toolTip = account.map { "GitSwitch — \($0.login)" } ?? "GitSwitch"
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            store.reload()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}

enum MenuBarIcon {
    /// The active account's avatar, clipped to a circle, drawn
    /// resolution-independently so it stays crisp on any display.
    static func circularAvatar(_ source: NSImage) -> NSImage {
        let size = NSSize(width: 19, height: 19)
        let image = NSImage(size: size, flipped: false) { rect in
            let circle = NSBezierPath(ovalIn: rect.insetBy(dx: 0.5, dy: 0.5))
            circle.addClip()
            source.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)
            NSColor.black.withAlphaComponent(0.15).setStroke()
            circle.lineWidth = 0.5
            circle.stroke()
            return true
        }
        image.isTemplate = false
        return image
    }

    static func fallback() -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .medium)
        let image = NSImage(
            systemSymbolName: "person.crop.circle.dashed",
            accessibilityDescription: "GitSwitch"
        )?.withSymbolConfiguration(config) ?? NSImage()
        image.isTemplate = true
        return image
    }
}
