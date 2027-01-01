import AVFoundation

struct PackError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

struct KeySound {
    var down: [AVAudioPCMBuffer] = []
    var up: [AVAudioPCMBuffer] = []
}

struct SoundPack {
    static let format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2)!

    let name: String
    let keys: [UInt16: KeySound]
    let fallback: KeySound

    func buffer(for code: UInt16, isDown: Bool) -> AVAudioPCMBuffer? {
        let sound = keys[code] ?? fallback
        return (isDown ? sound.down : sound.up).randomElement()
    }

    static func config(in folder: URL) throws -> [String: Any] {
        let data = try Data(contentsOf: folder.appendingPathComponent("config.json"))
        guard let config = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PackError("config.json is not a valid pack configuration.")
        }
        return config
    }

    static func load(from folder: URL) throws -> SoundPack {
        let config = try config(in: folder)
        let loader = AudioLoader(folder: folder)
        var keys: [UInt16: KeySound] = [:]
        var fallback = KeySound()

        if let definitions = (config["definitions"] ?? config["defs"]) as? [String: Any] {
            let multi = config["definition_method"] as? String == "multi"
            let shared = config["audio_file"] as? String
            for key in KeyMap.keys {
                guard let entry = definitions[key.name] as? [String: Any] else { continue }
                let own = entry["audio_file"] as? String ?? ""
                guard let file = multi && !own.isEmpty ? own : shared else { continue }
                let timing = entry["timing"] as? [[Double]] ?? []
                var sound = KeySound()
                if timing.isEmpty && multi {
                    sound.down = loader.buffers(file)
                } else if timing.count == 1 || timing.count == 2 {
                    sound.down = loader.slice(file, timing[0])
                    if timing.count == 2 { sound.up = loader.slice(file, timing[1]) }
                }
                keys[key.mac] = sound
            }
        } else if let defines = config["defines"] as? [String: Any] {
            let multi = config["key_define_type"] as? String == "multi"
            if multi {
                fallback.down = (config["sound"] as? String).map(loader.generic) ?? []
                fallback.up = (config["soundup"] as? String).map(loader.generic) ?? []
            }
            for key in KeyMap.keys {
                var sound = fallback
                var defined = false
                for code in key.legacy {
                    if multi {
                        if let file = defines["\(code)"] as? String, !file.isEmpty {
                            sound.down = loader.buffers(file)
                            defined = true
                        }
                        if let file = defines["\(code)-up"] as? String, !file.isEmpty {
                            sound.up = loader.buffers(file)
                            defined = true
                        }
                    } else if let file = config["sound"] as? String,
                              let range = defines["\(code)"] as? [Double], range.count == 2 {
                        sound.down = loader.slice(file, [range[0], range[0] + range[1]])
                        defined = true
                    }
                }
                if defined { keys[key.mac] = sound }
            }
        } else {
            throw PackError("This does not look like a Mechvibes pack.")
        }

        let playable = (Array(keys.values) + [fallback]).contains { !$0.down.isEmpty }
        guard playable else {
            throw loader.lastError ?? PackError("The pack has no playable sounds.")
        }
        let name = config["name"] as? String ?? folder.lastPathComponent
        return SoundPack(name: name, keys: keys, fallback: fallback)
    }
}

private final class AudioLoader {
    private let folder: URL
    private var files: [String: AVAudioPCMBuffer] = [:]
    private var slices: [String: AVAudioPCMBuffer] = [:]
    private(set) var lastError: Error?

    init(folder: URL) {
        self.folder = folder.standardizedFileURL.resolvingSymlinksInPath()
    }

    func buffers(_ file: String) -> [AVAudioPCMBuffer] {
        decode(file).map { [$0] } ?? []
    }

    func generic(_ pattern: String) -> [AVAudioPCMBuffer] {
        guard let open = pattern.firstIndex(of: "{"),
              let close = pattern[open...].firstIndex(of: "}") else { return buffers(pattern) }
        let bounds = pattern[pattern.index(after: open)..<close].split(separator: "-").compactMap { Int($0) }
        guard bounds.count == 2, bounds[0] <= bounds[1], bounds[1] - bounds[0] < 100 else { return [] }
        let head = String(pattern[..<open])
        let tail = String(pattern[pattern.index(after: close)...])
        return (bounds[0]...bounds[1]).flatMap { buffers("\(head)\($0)\(tail)") }
    }

    func slice(_ file: String, _ range: [Double]) -> [AVAudioPCMBuffer] {
        guard range.count == 2, let source = decode(file) else { return [] }
        let key = "\(file)|\(range[0])|\(range[1])"
        if let cached = slices[key] { return [cached] }
        let rate = SoundPack.format.sampleRate / 1000
        let total = Double(source.frameLength)
        let start = Int(max(0, min(range[0] * rate, total)))
        let end = Int(max(0, min(range[1] * rate, total)))
        guard end > start, let piece = copy(source, from: start, count: end - start) else { return [] }
        slices[key] = piece
        return [piece]
    }

    private func decode(_ file: String) -> AVAudioPCMBuffer? {
        if let cached = files[file] { return cached }
        do {
            let buffer = try read(file)
            files[file] = buffer
            return buffer
        } catch {
            lastError = PackError("Could not read \(file). macOS may not support this audio format.\n\(error.localizedDescription)")
            return nil
        }
    }

    private func read(_ name: String) throws -> AVAudioPCMBuffer {
        let url = folder.appendingPathComponent(name).standardizedFileURL.resolvingSymlinksInPath()
        guard url.path.hasPrefix(folder.path + "/") else { throw PackError("File is outside the pack.") }

        let file = try AVAudioFile(forReading: url)
        let source = file.processingFormat
        guard file.length > 0, Double(file.length) / source.sampleRate < 600,
              source.channelCount <= 2,
              let input = AVAudioPCMBuffer(pcmFormat: source, frameCapacity: AVAudioFrameCount(file.length))
        else { throw PackError("Unsupported audio file.") }
        try file.read(into: input)

        var output = input
        if source.sampleRate != SoundPack.format.sampleRate {
            let ratio = SoundPack.format.sampleRate / source.sampleRate
            guard let target = AVAudioFormat(standardFormatWithSampleRate: SoundPack.format.sampleRate, channels: source.channelCount),
                  let converter = AVAudioConverter(from: source, to: target),
                  let resampled = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: AVAudioFrameCount(Double(input.frameLength) * ratio) + 1024)
            else { throw PackError("Could not resample audio.") }
            var supplied = false
            var failure: NSError?
            converter.convert(to: resampled, error: &failure) { _, status in
                if supplied {
                    status.pointee = .endOfStream
                    return nil
                }
                supplied = true
                status.pointee = .haveData
                return input
            }
            if let failure { throw failure }
            output = resampled
        }

        guard let stereo = copy(output, from: 0, count: Int(output.frameLength)) else {
            throw PackError("Empty audio file.")
        }
        return stereo
    }

    private func copy(_ source: AVAudioPCMBuffer, from start: Int, count: Int) -> AVAudioPCMBuffer? {
        guard count > 0, let input = source.floatChannelData,
              let result = AVAudioPCMBuffer(pcmFormat: SoundPack.format, frameCapacity: AVAudioFrameCount(count)),
              let output = result.floatChannelData else { return nil }
        result.frameLength = AVAudioFrameCount(count)
        let channels = Int(source.format.channelCount)
        for channel in 0..<2 {
            output[channel].update(from: input[min(channel, channels - 1)] + start, count: count)
        }
        return result
    }
}
