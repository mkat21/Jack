import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var model: AppModel?
    private var hotKey: HotKey?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let model = AppModel()
        self.model = model

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        statusItem = item

        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentSize = NSSize(width: 380, height: 600)
        popover.contentViewController = NSHostingController(rootView: PanelView().environmentObject(model))
        self.popover = popover

        model.onStateChange = { [weak self] in self?.updateIcon() }
        model.closePanel = { [weak self] in self?.popover?.performClose(nil) }
        hotKey = HotKey.openPanel { [weak self] in self?.togglePanel() }

        updateIcon()
        model.start()
    }

    @objc private func togglePanel() {
        guard let popover, let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            model?.refresh()
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    /// The menu bar icon shows the two states worth seeing at a glance.
    private func updateIcon() {
        guard let model else { return }
        let symbol: String
        if model.micMuted {
            symbol = "mic.slash.fill"
        } else if model.awakeOn {
            symbol = "cup.and.saucer.fill"
        } else {
            symbol = "bolt.circle.fill"
        }
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Jack")
        image?.isTemplate = true
        statusItem?.button?.image = image
    }
}
