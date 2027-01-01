import AppKit
import ServiceManagement
import UniformTypeIdentifiers

@MainActor
final class AppModel {
    var onChange: (() -> Void)?

    private let sound = SoundEngine()
    private lazy var listener = KeyListener { [weak self] code, isDown in
        self?.sound.play(code, isDown: isDown)
    }

    var isListening: Bool { listener.isRunning }

    var enabled: Bool {
        get { Settings.enabled }
        set {
            Settings.enabled = newValue
            listener.isPaused = !newValue
            if newValue { sound.start() } else { sound.stop() }
            onChange?()
        }
    }

    var volume: Float {
        get { sound.volume }
        set {
            sound.volume = newValue
            Settings.volume = newValue
        }
    }

    var selectedPack: String? { sound.pack == nil ? nil : PackStore.selected }

    var launchAtLogin: Bool { SMAppService.mainApp.status == .enabled }

    func start() {
        sound.volume = Settings.volume
        if let id = PackStore.selected { sound.pack = try? PackStore.load(id) }
        listener.isPaused = !enabled
        listener.start()
        if enabled { sound.start() }
    }

    func refreshListener() {
        listener.start()
    }

    func sleep() {
        sound.stop()
    }

    func wake() {
        listener.resume()
    }

    func preview() {
        sound.preview()
    }

    func preview(_ id: String?) {
        if id == selectedPack {
            sound.preview()
            return
        }
        do {
            sound.preview(try id.map { try PackStore.load($0) })
        } catch {
            show("Could not load the pack", error)
        }
    }

    func selectPack(_ id: String?) {
        if let id {
            do {
                sound.pack = try PackStore.load(id)
                PackStore.selected = id
            } catch {
                show("Could not load the pack", error)
            }
        } else {
            PackStore.selected = nil
            sound.pack = nil
        }
        onChange?()
    }

    func importPack() {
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
        onChange?()
    }

    func deletePack(_ entry: PackEntry) {
        let alert = NSAlert()
        alert.messageText = "Delete \(entry.name)?"
        alert.informativeText = "The pack will be moved to the Trash."
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            try PackStore.delete(entry)
            if PackStore.selected == entry.folder.lastPathComponent {
                PackStore.selected = nil
                sound.pack = nil
            }
        } catch {
            show("Could not delete the pack", error)
        }
        onChange?()
    }

    func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled:
                try service.unregister()
            case .requiresApproval:
                SMAppService.openSystemSettingsLoginItems()
            default:
                try service.register()
            }
        } catch {
            show("Could not change Launch at Login", error)
        }
        onChange?()
    }

    func explainPermission() {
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

    private func show(_ title: String, _ error: Error) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = error.localizedDescription
        NSApp.activate()
        alert.runModal()
    }
}
