import AppKit
import UniformTypeIdentifiers

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let sound = SoundEngine()
    private lazy var listener = KeyListener { [weak self] code, isDown in
        self?.sound.play(code, isDown: isDown)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Clacksy")

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        if let id = PackStore.selected { sound.pack = try? PackStore.load(id) }
        listener.start()
        if !listener.isRunning { explainPermission() }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        listener.start()
        menu.removeAllItems()
        menu.addItem(NSMenuItem(title: listener.isRunning ? "Listening" : "Input Monitoring needed", action: nil, keyEquivalent: ""))
        if !listener.isRunning {
            menu.addItem(item("Allow Input Monitoring…", #selector(explainPermission)))
        }
        menu.addItem(.separator())

        let packs = PackStore.list()
        let click = item("Default Click", #selector(selectPack(_:)))
        click.state = sound.pack == nil ? .on : .off
        menu.addItem(click)
        for pack in packs {
            let entry = item(pack.name, #selector(selectPack(_:)))
            entry.representedObject = pack.folder.lastPathComponent
            entry.state = sound.pack != nil && PackStore.selected == pack.folder.lastPathComponent ? .on : .off
            menu.addItem(entry)
        }
        menu.addItem(.separator())
        menu.addItem(item("Import Pack…", #selector(importPack)))

        if !packs.isEmpty {
            let submenu = NSMenu()
            for pack in packs {
                let entry = item(pack.name, #selector(deletePack(_:)))
                entry.representedObject = pack.folder
                submenu.addItem(entry)
            }
            let parent = NSMenuItem(title: "Delete Pack", action: nil, keyEquivalent: "")
            parent.submenu = submenu
            menu.addItem(parent)
        }

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Clacksy", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func selectPack(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else {
            PackStore.selected = nil
            sound.pack = nil
            return
        }
        do {
            sound.pack = try PackStore.load(id)
            PackStore.selected = id
        } catch {
            show("Could not load the pack", error)
        }
    }

    @objc private func importPack() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.zip]
        panel.message = "Choose a Mechvibes pack zip"
        NSApp.activate()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let result = try PackStore.importZip(url)
            sound.pack = result.pack
            PackStore.selected = result.id
        } catch {
            show("Could not import the pack", error)
        }
    }

    @objc private func deletePack(_ sender: NSMenuItem) {
        guard let folder = sender.representedObject as? URL else { return }
        let alert = NSAlert()
        alert.messageText = "Delete \(sender.title)?"
        alert.informativeText = "The pack will be moved to the Trash."
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            try PackStore.delete(PackEntry(folder: folder, name: sender.title))
            if PackStore.selected == folder.lastPathComponent {
                PackStore.selected = nil
                sound.pack = nil
            }
        } catch {
            show("Could not delete the pack", error)
        }
    }

    private func show(_ title: String, _ error: Error) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = error.localizedDescription
        NSApp.activate()
        alert.runModal()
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
