import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let permissionItem = NSMenuItem(title: "Allow Input Monitoring…", action: #selector(explainPermission), keyEquivalent: "")
    private let sound = SoundEngine()
    private lazy var listener = KeyListener { [weak self] in self?.sound.play() }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Clacksy")

        let menu = NSMenu()
        menu.delegate = self
        permissionItem.target = self
        menu.addItem(statusLine)
        menu.addItem(permissionItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Clacksy", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu

        refresh()
        if !listener.isRunning { explainPermission() }
    }

    func menuWillOpen(_ menu: NSMenu) {
        refresh()
    }

    private func refresh() {
        listener.start()
        statusLine.title = listener.isRunning ? "Listening" : "Input Monitoring needed"
        permissionItem.isHidden = listener.isRunning
    }

    @objc private func explainPermission() {
        let alert = NSAlert()
        alert.messageText = "Clacksy needs Input Monitoring"
        alert.informativeText = """
        This lets Clacksy know when a key is pressed, so it can play a sound. It does not save or send what you type.

        Turn Clacksy on under Privacy & Security → Input Monitoring, then quit and reopen it.
        """
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Later")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        KeyListener.requestPermission()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }
}
