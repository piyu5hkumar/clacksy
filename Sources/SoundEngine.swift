import AVFoundation

final class SoundEngine {
    private static let idleLimit: TimeInterval = 30

    private let engine = AVAudioEngine()
    private let players = (0..<12).map { _ in AVAudioPlayerNode() }
    private let click: AVAudioPCMBuffer
    private var nextPlayer = 0
    private var observer: NSObjectProtocol?
    private var idleTimer: Timer?
    private var lastPlay: TimeInterval = 0

    var pack: SoundPack? {
        didSet { players.forEach { $0.stop() } }
    }

    var volume: Float {
        get { engine.mainMixerNode.outputVolume }
        set { engine.mainMixerNode.outputVolume = newValue }
    }

    init() {
        let format = SoundPack.format
        click = SoundEngine.makeClick(format)
        for player in players {
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
        }
        observer = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in self?.stop() }
    }

    func play(_ code: UInt16, isDown: Bool) {
        if let pack {
            if let buffer = pack.buffer(for: code, isDown: isDown) { schedule(buffer) }
        } else if isDown && !KeyMap.isModifier(code) {
            schedule(click)
        }
    }

    func preview() {
        preview(pack)
    }

    func preview(_ pack: SoundPack?) {
        var buffers = Array(repeating: click, count: 5)
        if let pack {
            buffers = [0, 1, 2, 49, 36].compactMap { pack.buffer(for: $0, isDown: true) }
            if buffers.isEmpty {
                buffers = Array(pack.keys.values.compactMap { $0.down.first }.prefix(5))
            }
        }
        for (index, buffer) in buffers.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 0.18) { [weak self] in
                self?.schedule(buffer)
            }
        }
    }

    func start() {
        guard !engine.isRunning else { return }
        players.forEach { $0.stop() }
        do {
            try engine.start()
            lastPlay = ProcessInfo.processInfo.systemUptime
            checkIdle(after: SoundEngine.idleLimit)
        } catch {
            NSLog("Clacksy: audio engine failed to start: \(error.localizedDescription)")
        }
    }

    func stop() {
        idleTimer?.invalidate()
        idleTimer = nil
        players.forEach { $0.stop() }
        engine.stop()
    }

    private func schedule(_ buffer: AVAudioPCMBuffer) {
        start()
        guard engine.isRunning else { return }
        lastPlay = ProcessInfo.processInfo.systemUptime
        let player = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % players.count
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !player.isPlaying { player.play() }
    }

    private func checkIdle(after delay: TimeInterval) {
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            guard let self else { return }
            let idle = ProcessInfo.processInfo.systemUptime - self.lastPlay
            if idle >= SoundEngine.idleLimit {
                self.stop()
            } else {
                self.checkIdle(after: SoundEngine.idleLimit - idle)
            }
        }
        idleTimer?.tolerance = 2
    }

    private static func makeClick(_ format: AVAudioFormat) -> AVAudioPCMBuffer {
        let frames = AVAudioFrameCount(format.sampleRate * 0.03)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        for i in 0..<Int(frames) {
            let time = Double(i) / format.sampleRate
            let tone = sin(2 * .pi * 1_800 * time)
            let noise = Double.random(in: -1...1)
            let sample = Float((0.4 * tone + 0.6 * noise) * exp(-time * 220) * 0.5)
            for channel in 0..<Int(format.channelCount) {
                buffer.floatChannelData![channel][i] = sample
            }
        }
        return buffer
    }
}
