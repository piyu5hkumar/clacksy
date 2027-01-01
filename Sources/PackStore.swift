import Foundation

struct PackEntry {
    let folder: URL
    let name: String
}

enum PackStore {
    private static let selectedKey = "selectedPack"

    static var root: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appendingPathComponent("Clacksy/Packs", isDirectory: true)
    }

    static var selected: String? {
        get { UserDefaults.standard.string(forKey: selectedKey) }
        set { UserDefaults.standard.set(newValue, forKey: selectedKey) }
    }

    static func list() -> [PackEntry] {
        let folders = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []
        return folders.compactMap { folder in
            guard let config = try? SoundPack.config(in: folder) else { return nil }
            return PackEntry(folder: folder, name: config["name"] as? String ?? folder.lastPathComponent)
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static func load(_ id: String) throws -> SoundPack {
        try SoundPack.load(from: root.appendingPathComponent(id, isDirectory: true))
    }

    static func importZip(_ zip: URL) throws -> (id: String, pack: SoundPack) {
        let files = FileManager.default
        let entries = try run("/usr/bin/zipinfo", ["-1", zip.path]).split(separator: "\n")
        let unsafe = entries.contains { $0.hasPrefix("/") || $0.split(separator: "/").contains("..") }
        guard !unsafe else { throw PackError("The zip contains unsafe file paths.") }

        let temporary = files.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try files.createDirectory(at: temporary, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: temporary) }
        _ = try run("/usr/bin/ditto", ["-x", "-k", zip.path, temporary.path])

        var folder: URL?
        var size = 0
        let keys: [URLResourceKey] = [.isSymbolicLinkKey, .fileSizeKey]
        let enumerator = files.enumerator(at: temporary, includingPropertiesForKeys: keys)
        while let url = enumerator?.nextObject() as? URL {
            let values = try url.resourceValues(forKeys: Set(keys))
            if values.isSymbolicLink == true { throw PackError("The zip contains links.") }
            size += values.fileSize ?? 0
            if url.lastPathComponent == "config.json" && !url.path.contains("__MACOSX") {
                folder = url.deletingLastPathComponent()
            }
        }
        guard size < 200_000_000 else { throw PackError("The pack is too large.") }
        guard let folder else { throw PackError("No config.json found in the zip.") }

        let pack = try SoundPack.load(from: folder)
        var id = pack.name.components(separatedBy: CharacterSet(charactersIn: "/:")).joined(separator: "-")
        id = String(id.drop(while: { $0 == "." }).prefix(80))
        if id.isEmpty { id = UUID().uuidString }

        try files.createDirectory(at: root, withIntermediateDirectories: true)
        let destination = root.appendingPathComponent(id, isDirectory: true)
        if files.fileExists(atPath: destination.path) {
            try files.trashItem(at: destination, resultingItemURL: nil)
        }
        try files.moveItem(at: folder, to: destination)
        return (id, pack)
    }

    static func delete(_ entry: PackEntry) throws {
        try FileManager.default.trashItem(at: entry.folder, resultingItemURL: nil)
    }

    private static func run(_ tool: String, _ arguments: [String]) throws -> String {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw PackError("Could not open the zip file.") }
        return String(decoding: data, as: UTF8.self)
    }
}
