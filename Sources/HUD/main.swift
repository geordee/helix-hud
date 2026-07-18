import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let panel = HUDPanel()
    private var hotKeys: HotKeys?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let settings = Settings.load() // creates ~/.config/hud/settings.json on first launch
        let hotKeySpec = HotKeySpec.parse(settings.hotkey) ?? .fallback

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: "keyboard",
                accessibilityDescription: "Shortcut HUD"
            )
        }

        let menu = NSMenu()
        let toggleItem = NSMenuItem(
            title: "Toggle HUD", action: #selector(toggleHUD),
            keyEquivalent: hotKeySpec.keyEquivalent)
        toggleItem.keyEquivalentModifierMask = hotKeySpec.menuModifiers
        menu.addItem(toggleItem)
        menu.addItem(NSMenuItem(
            title: "Open Settings…", action: #selector(openSettings), keyEquivalent: ","))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(
            title: "Quit HUD", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu

        hotKeys = HotKeys(spec: hotKeySpec) { [weak self] in self?.panel.toggle() }
    }

    @objc private func toggleHUD() {
        panel.toggle()
    }

    @objc private func openSettings() {
        _ = Settings.load() // ensures the default file exists
        NSWorkspace.shared.open(Settings.configFile)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
