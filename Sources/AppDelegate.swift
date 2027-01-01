import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let model = AppModel()
    private var statusItem: NSStatusItem!
    private var window: SettingsWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let openedAtLogin = launchedAtLogin()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = menuBarImage()
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        model.onChange = { [weak self] in self?.refresh() }
        model.start()
        refresh()

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)

        if !openedAtLogin { showSettings() }
        if !model.isListening { model.explainPermission() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        model.refreshListener()
        menu.removeAllItems()
        if !model.isListening {
            menu.addItem(item("Allow Input Monitoring…", #selector(allowMonitoring)))
            menu.addItem(.separator())
        }

        let enabled = item("Enabled", #selector(toggleEnabled))
        enabled.state = model.enabled ? .on : .off
        menu.addItem(enabled)
        menu.addItem(volumeItem())
        menu.addItem(item("Preview Sound", #selector(preview)))
        menu.addItem(.separator())

        let packs = PackStore.list()
        let click = item("Default Click", #selector(selectPack(_:)))
        click.state = model.selectedPack == nil ? .on : .off
        menu.addItem(click)
        for pack in packs {
            let entry = item(pack.name, #selector(selectPack(_:)))
            entry.representedObject = pack.folder.lastPathComponent
            entry.state = model.selectedPack == pack.folder.lastPathComponent ? .on : .off
            menu.addItem(entry)
        }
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
        let login = item("Launch at Login", #selector(toggleLogin))
        login.state = model.launchAtLogin ? .on : .off
        menu.addItem(login)
        menu.addItem(item("Settings…", #selector(showSettings)))
        menu.addItem(NSMenuItem(title: "Quit Clacksy", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    private func volumeItem() -> NSMenuItem {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 220, height: 28))
        let label = NSTextField(labelWithString: "Volume")
        label.frame = NSRect(x: 14, y: 6, width: 55, height: 16)
        let slider = NSSlider(value: Double(model.volume), minValue: 0, maxValue: 1, target: self, action: #selector(changeVolume(_:)))
        slider.frame = NSRect(x: 76, y: 3, width: 130, height: 22)
        view.addSubview(label)
        view.addSubview(slider)
        let item = NSMenuItem()
        item.view = view
        return item
    }

    private func menuBarImage() -> NSImage? {
        guard let image = Bundle.main.image(forResource: "MenuBarIcon") else {
            return NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Clacksy")
        }
        image.size = NSSize(width: 24, height: 16)
        image.isTemplate = true
        image.accessibilityDescription = "Clacksy"
        return image
    }

    private func refresh() {
        statusItem.button?.appearsDisabled = !model.enabled
        window?.refresh()
    }

    private func launchedAtLogin() -> Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == AEEventID(kAEOpenApplication) else { return false }
        return event.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
    }

    @objc private func showSettings() {
        if window == nil {
            window = SettingsWindow(model: model) { [weak self] in self?.window = nil }
        }
        window?.show()
    }

    @objc private func toggleEnabled() { model.enabled.toggle() }
    @objc private func changeVolume(_ sender: NSSlider) { model.volume = sender.floatValue }
    @objc private func preview() { model.preview() }
    @objc private func importPack() { model.importPack() }
    @objc private func toggleLogin() { model.toggleLaunchAtLogin() }
    @objc private func allowMonitoring() { model.explainPermission() }
    @objc private func willSleep() { model.sleep() }
    @objc private func didWake() { model.wake() }

    @objc private func selectPack(_ sender: NSMenuItem) {
        model.selectPack(sender.representedObject as? String)
    }

    @objc private func deletePack(_ sender: NSMenuItem) {
        guard let folder = sender.representedObject as? URL else { return }
        model.deletePack(PackEntry(folder: folder, name: sender.title))
    }
}
