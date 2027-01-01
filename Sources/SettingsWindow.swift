import AppKit

@MainActor
final class SettingsWindow: NSObject, NSWindowDelegate {
    private static let width: CGFloat = 380
    private static let cardWidth: CGFloat = 340

    private let model: AppModel
    private let onClose: () -> Void
    private let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
    private let stack = NSStackView()
    private let status = NSTextField(labelWithString: "")
    private let packList = NSStackView()
    private let packScroll = NSScrollView()
    private var packHeight: NSLayoutConstraint!
    private let slider = NSSlider()
    private let enabledSwitch = NSSwitch()
    private let loginSwitch = NSSwitch()
    private var permissionButton: NSButton!

    init(model: AppModel, onClose: @escaping () -> Void) {
        self.model = model
        self.onClose = onClose
        super.init()

        permissionButton = button("Allow Input Monitoring…", "lock.open", #selector(allowMonitoring))

        enabledSwitch.target = self
        enabledSwitch.action = #selector(toggleEnabled)
        loginSwitch.target = self
        loginSwitch.action = #selector(toggleLogin)
        slider.minValue = 0
        slider.maxValue = 1
        slider.target = self
        slider.action = #selector(changeVolume)

        let general = card([
            row([label("Enabled"), spacer(), enabledSwitch]),
            row([label("Launch at Login"), spacer(), loginSwitch]),
        ])
        let volume = card([
            row([symbol("speaker.fill"), slider, symbol("speaker.wave.3.fill")]),
        ])

        [header(), permissionButton, general, packHeading(), packCard(), volume].forEach { stack.addArrangedSubview($0) }
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 14
        stack.setCustomSpacing(26, after: general)
        stack.edgeInsets = NSEdgeInsets(top: 36, left: 20, bottom: 20, right: 20)
        stack.widthAnchor.constraint(equalToConstant: SettingsWindow.width).isActive = true

        window.title = "Clacksy"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.contentView = stack
        window.isReleasedWhenClosed = false
        window.delegate = self
        refresh()
        window.center()
    }

    func show() {
        refresh()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func refresh() {
        let listening = model.isListening
        let color: NSColor = !listening ? .systemOrange : model.enabled ? .systemGreen : .systemGray
        let text = !listening ? "Input Monitoring needed" : model.enabled ? "Listening" : "Disabled"
        let line = NSMutableAttributedString(string: "●  ", attributes: [.foregroundColor: color])
        line.append(NSAttributedString(string: text, attributes: [.foregroundColor: NSColor.secondaryLabelColor]))
        status.attributedStringValue = line

        permissionButton.isHidden = listening
        enabledSwitch.state = model.enabled ? .on : .off
        loginSwitch.state = model.launchAtLogin ? .on : .off
        slider.floatValue = model.volume

        reloadPacks()

        stack.layoutSubtreeIfNeeded()
        window.setContentSize(stack.fittingSize)
    }

    func windowDidBecomeKey(_ notification: Notification) {
        model.refreshListener()
        refresh()
    }

    func windowWillClose(_ notification: Notification) {
        onClose()
    }

    private func header() -> NSView {
        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.widthAnchor.constraint(equalToConstant: 72).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 72).isActive = true
        let title = NSTextField(labelWithString: "Clacksy")
        title.font = .systemFont(ofSize: 20, weight: .semibold)
        let header = NSStackView(views: [icon, title, status])
        header.orientation = .vertical
        header.spacing = 4
        return header
    }

    private func packHeading() -> NSView {
        let title = NSTextField(labelWithString: "Sound Packs")
        title.font = .systemFont(ofSize: 14, weight: .semibold)
        let heading = NSStackView(views: [title, spacer(), NSButton(title: "Import", target: self, action: #selector(importPack))])
        heading.widthAnchor.constraint(equalToConstant: SettingsWindow.cardWidth).isActive = true
        return heading
    }

    private func packCard() -> NSView {
        packList.orientation = .vertical
        packList.spacing = 0
        packList.translatesAutoresizingMaskIntoConstraints = false

        let clip = FlippedClipView()
        clip.drawsBackground = false
        packScroll.contentView = clip
        packScroll.documentView = packList
        packScroll.drawsBackground = false
        packScroll.hasVerticalScroller = true
        packScroll.autohidesScrollers = true
        packScroll.translatesAutoresizingMaskIntoConstraints = false
        packHeight = packScroll.heightAnchor.constraint(equalToConstant: 44)

        let card = CardView()
        card.addSubview(packScroll)
        NSLayoutConstraint.activate([
            packHeight,
            packList.topAnchor.constraint(equalTo: clip.topAnchor),
            packList.leadingAnchor.constraint(equalTo: clip.leadingAnchor),
            packList.widthAnchor.constraint(equalToConstant: SettingsWindow.cardWidth),
            packScroll.widthAnchor.constraint(equalToConstant: SettingsWindow.cardWidth),
            packScroll.topAnchor.constraint(equalTo: card.topAnchor),
            packScroll.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            packScroll.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            packScroll.trailingAnchor.constraint(equalTo: card.trailingAnchor),
        ])
        return card
    }

    private func reloadPacks() {
        packList.arrangedSubviews.forEach { $0.removeFromSuperview() }
        var rows = [packRow("Default Click", nil)]
        rows += PackStore.list().map { packRow($0.name, $0.folder.lastPathComponent) }
        add(rows, to: packList)
        packList.layoutSubtreeIfNeeded()
        packHeight.constant = min(packList.fittingSize.height, 270)
    }

    private func packRow(_ name: String, _ id: String?) -> NSStackView {
        let title = label(name)
        title.lineBreakMode = .byTruncatingTail
        title.toolTip = name
        title.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let state: NSView
        if model.selectedPack == id {
            let current = label("In use")
            current.textColor = .systemGreen
            current.font = .systemFont(ofSize: 12, weight: .medium)
            state = current
        } else {
            let use = NSButton(title: "Use", target: self, action: #selector(usePack(_:)))
            use.controlSize = .small
            use.identifier = id.map { NSUserInterfaceItemIdentifier($0) }
            state = use
        }

        var views = [title, spacer(), state, iconButton("play.fill", "Preview", #selector(previewPack(_:)), id)]
        if let id {
            let trash = iconButton("trash", "Delete", #selector(deletePack(_:)), id)
            trash.contentTintColor = .systemRed
            views.append(trash)
        } else {
            let gap = NSView()
            gap.widthAnchor.constraint(equalToConstant: 24).isActive = true
            views.append(gap)
        }
        return row(views)
    }

    private func iconButton(_ symbolName: String, _ help: String, _ action: Selector, _ id: String? = nil) -> NSButton {
        let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: help) ?? NSImage()
        let button = NSButton(image: image, target: self, action: action)
        button.isBordered = false
        button.toolTip = help
        button.identifier = id.map { NSUserInterfaceItemIdentifier($0) }
        button.widthAnchor.constraint(equalToConstant: 24).isActive = true
        button.heightAnchor.constraint(equalToConstant: 24).isActive = true
        return button
    }

    private func add(_ rows: [NSView], to content: NSStackView) {
        for (index, row) in rows.enumerated() {
            if index > 0 {
                let line = NSBox()
                line.boxType = .separator
                content.addArrangedSubview(line)
                line.widthAnchor.constraint(equalToConstant: SettingsWindow.cardWidth - 24).isActive = true
            }
            content.addArrangedSubview(row)
            row.widthAnchor.constraint(equalToConstant: SettingsWindow.cardWidth).isActive = true
        }
    }

    private func card(_ rows: [NSView]) -> NSView {
        let content = NSStackView()
        content.orientation = .vertical
        content.spacing = 0
        content.translatesAutoresizingMaskIntoConstraints = false
        add(rows, to: content)

        let card = CardView()
        card.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: card.topAnchor),
            content.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: card.trailingAnchor),
        ])
        return card
    }

    private func row(_ views: [NSView]) -> NSStackView {
        let row = NSStackView(views: views)
        row.spacing = 8
        row.edgeInsets = NSEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)
        row.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        return row
    }

    private func label(_ text: String) -> NSTextField {
        NSTextField(labelWithString: text)
    }

    private func spacer() -> NSView {
        let view = NSView()
        view.setContentHuggingPriority(.init(1), for: .horizontal)
        return view
    }

    private func symbol(_ name: String) -> NSImageView {
        let view = NSImageView(image: NSImage(systemSymbolName: name, accessibilityDescription: nil) ?? NSImage())
        view.contentTintColor = .secondaryLabelColor
        return view
    }

    private func button(_ title: String, _ symbolName: String, _ action: Selector) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)
        button.imagePosition = .imageLeading
        return button
    }

    @objc private func toggleEnabled() { model.enabled = enabledSwitch.state == .on }
    @objc private func toggleLogin() { model.toggleLaunchAtLogin() }
    @objc private func changeVolume() { model.volume = slider.floatValue }
    @objc private func importPack() { model.importPack() }
    @objc private func allowMonitoring() { model.explainPermission() }

    @objc private func usePack(_ sender: NSButton) {
        model.selectPack(sender.identifier?.rawValue)
    }

    @objc private func previewPack(_ sender: NSButton) {
        model.preview(sender.identifier?.rawValue)
    }

    @objc private func deletePack(_ sender: NSButton) {
        guard let id = sender.identifier?.rawValue,
              let pack = PackStore.list().first(where: { $0.folder.lastPathComponent == id }) else { return }
        model.deletePack(pack)
    }
}

private final class FlippedClipView: NSClipView {
    override var isFlipped: Bool { true }
}

private final class CardView: NSView {
    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.cornerRadius = 10
        layer?.backgroundColor = NSColor.quaternarySystemFill.cgColor
    }
}
