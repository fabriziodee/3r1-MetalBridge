import Foundation

struct ShaderPreparation {
    let startedAt: Date
    let logURL: URL?
    var lastReport: ContainerReport?

    struct ContainerReport {
        let completed: Int
        let total: Int

        var fractionCompleted: Double { Double(completed) / Double(total) }

        init?(_ line: String) {
            let pattern = #/forjavi-play: shaders: ([0-9]+) of ([0-9]+) containers \([0-9]+%\)/#
            guard let match = line.prefixMatch(of: pattern),
                  let completed = Int(match.1), let total = Int(match.2),
                  total > 0, completed <= total else { return nil }
            self.completed = completed
            self.total = total
        }
    }

    static var logDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/3r1 MetalBridge", isDirectory: true)
    }

    static func progressLog(from announcement: String, directory: URL = logDirectory) -> URL? {
        guard let marker = announcement.range(of: "). Log: "),
              announcement.hasPrefix("ForjaVI (") else { return nil }
        let path = String(announcement[marker.upperBound...])
        guard path.hasPrefix("/") else { return nil }
        let log = URL(fileURLWithPath: path).standardizedFileURL
        guard log.deletingLastPathComponent().path == directory.standardizedFileURL.path,
              log.pathExtension == "log" else { return nil }
        return log.deletingPathExtension().appendingPathExtension("ahead.txt")
    }

    var lastLogUpdate: Date? {
        guard let logURL,
              let attributes = try? FileManager.default.attributesOfItem(atPath: logURL.path),
              attributes[.type] as? FileAttributeType == .typeRegular else { return nil }
        return attributes[.modificationDate] as? Date
    }
}
