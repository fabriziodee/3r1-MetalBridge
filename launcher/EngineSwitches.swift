import Foundation

struct EngineSwitch: Decodable, Identifiable, Sendable {
    let key: String
    let name: String
    let summary: String
    let group: String
    let values: String
    let `default`: String
    let needs: String?
    let effect: String?

    var id: String { key }

    var choices: [String] {
        let parts = values.split(separator: "|").map(String.init)
        return parts.count > 1 && parts.allSatisfy {
            $0.range(of: #"^[A-Za-z0-9_.%+,=-]+$"#, options: .regularExpression) != nil
        } ? parts : []
    }

    func matches(_ search: String) -> Bool {
        search.split(whereSeparator: \.isWhitespace).allSatisfy {
            "\(key) \(name) \(group) \(summary)".localizedCaseInsensitiveContains($0)
        }
    }
}

enum EngineSwitches {
    static func catalog(engine: String, viceMac: Bool) -> [EngineSwitch] {
        guard !engine.isEmpty else { return [] }
        let mac = URL(fileURLWithPath: engine).appendingPathComponent("tools/macos")
        if viceMac {
            let file = mac.appendingPathComponent("launcher/data/switches.json")
            guard let data = try? Data(contentsOf: file),
                  let switches = try? JSONDecoder().decode([EngineSwitch].self, from: data) else { return [] }
            return switches.filter { accepts($0.key, viceMac: true) }.sorted { $0.key < $1.key }
        }

        let manager = FileManager.default
        let paths = ["forjavi-play.sh", "profile-zverdvd.txt", "profile-zverdvd_eco.txt"]
            .map { mac.appendingPathComponent($0) }
        let profiles = (try? manager.contentsOfDirectory(at: mac.appendingPathComponent("zverdvd"),
                                                         includingPropertiesForKeys: nil)) ?? []
        let pattern = try? NSRegularExpression(pattern: #"\b(?:VICTORY|ZV)_[A-Z0-9_]+\b"#)
        let keys = (paths + profiles.filter { $0.pathExtension == "txt" }).reduce(into: Set<String>()) { keys, file in
            guard let text = try? String(contentsOf: file, encoding: .utf8), let pattern else { return }
            for match in pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                if let range = Range(match.range, in: text) {
                    let key = String(text[range])
                    if accepts(key, viceMac: false) { keys.insert(key) }
                }
            }
        }
        return keys.sorted().map {
            EngineSwitch(key: $0, name: $0, summary: "", group: "MetalBridge ARM64", values: "",
                         default: "", needs: nil, effect: nil)
        }
    }

    static func accepts(_ name: String, viceMac: Bool) -> Bool {
        let pattern = viceMac
            ? #"^(?:WINMAC_[A-Z0-9_]+|RAYS|RAYS_PLUS|WINEMSYNC|WINESYNC)$"#
            : #"^(?:VICTORY|ZV)_[A-Z0-9_]+$"#
        return name != "ZV_TRANSLATE_SKIP" && acceptsValue(name)
            && name.range(of: pattern, options: .regularExpression) != nil
    }

    static func acceptsValue(_ value: String) -> Bool {
        !value.unicodeScalars.contains { $0.value == 0 || $0.value == 10 || $0.value == 13 }
    }

    static func workspace() throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("metalbridge-launch.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false,
                                                 attributes: [.posixPermissions: 0o700])
        return folder
    }

    static func write(_ switches: [String: String], to folder: URL, viceMac: Bool) throws -> URL {
        let data = try switches.keys.sorted().map { key in
            guard let value = switches[key], accepts(key, viceMac: viceMac), acceptsValue(value) else {
                throw CocoaError(.fileWriteInapplicableStringEncoding)
            }
            return "\(key)=\(value)\n"
        }.joined()
        let file = folder.appendingPathComponent("engine-switches")
        try Data(data.utf8).write(to: file, options: .atomic)
        return file
    }
}
