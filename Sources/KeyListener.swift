import CoreGraphics
import Foundation

final class KeyListener {
    private var tap: CFMachPort?
    private let onKey: (UInt16, Bool) -> Void

    init(onKey: @escaping (UInt16, Bool) -> Void) {
        self.onKey = onKey
    }

    static var hasPermission: Bool { CGPreflightListenEventAccess() }

    static func requestPermission() {
        _ = CGRequestListenEventAccess()
    }

    var isRunning: Bool { tap != nil }

    var isPaused = false {
        didSet { if let tap { CGEvent.tapEnable(tap: tap, enable: !isPaused) } }
    }

    func resume() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: !isPaused) }
    }

    func start() {
        guard tap == nil, KeyListener.hasPermission else { return }

        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
        let mask = types.reduce(CGEventMask(0)) { $0 | CGEventMask(1 << $1.rawValue) }

        let callback: CGEventTapCallBack = { _, type, event, context in
            if let context {
                Unmanaged<KeyListener>.fromOpaque(context).takeUnretainedValue().handle(type, event)
            }
            return Unmanaged.passUnretained(event)
        }

        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .tailAppendEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: !isPaused)
        tap = port
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            resume()
            return
        }
        let code = UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
        switch type {
        case .keyDown:
            if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 { onKey(code, true) }
        case .keyUp:
            onKey(code, false)
        case .flagsChanged:
            if code == KeyMap.capsLock {
                onKey(code, true)
            } else if let flag = KeyMap.modifierFlags[code] {
                onKey(code, event.flags.rawValue & flag != 0)
            }
        default:
            break
        }
    }
}
