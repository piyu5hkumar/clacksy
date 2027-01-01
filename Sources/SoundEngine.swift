import AVFoundation

final class SoundEngine {
    private let engine = AVAudioEngine()
    private let players = (0..<12).map { _ in AVAudioPlayerNode() }
    private let click: AVAudioPCMBuffer
    private var nextPlayer = 0
    private var observer: NSObjectProtocol?
    var pack: SoundPack? {
        didSet { players.forEach { $0.stop() } }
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
        ) { [weak self] _ in self?.start() }
        start()
    }

    func play(_ code: UInt16, isDown: Bool) {
        let buffer: AVAudioPCMBuffer?
        if let pack {
            buffer = pack.buffer(for: code, isDown: isDown)
        } else {
            buffer = isDown && !KeyMap.isModifier(code) ? click : nil
        }
        guard let buffer else { return }
        if !engine.isRunning { start() }
        guard engine.isRunning else { return }
        let player = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % players.count
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !player.isPlaying { player.play() }
    }

    private func start() {
        guard !engine.isRunning else { return }
        players.forEach { $0.stop() }
        do {
            try engine.start()
        } catch {
            NSLog("Clacksy: audio engine failed to start: \(error.localizedDescription)")
        }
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
