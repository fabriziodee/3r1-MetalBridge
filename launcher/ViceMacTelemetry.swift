import Foundation

struct ViceMacTelemetry: Sendable {
    let renderedFPS: Double
    let displayedFPS: Double
    let frameGeneration: Int
    let renderedP95Milliseconds: Double

    static func read(_ log: URL) -> ViceMacTelemetry? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: log.path),
              let modified = attributes[.modificationDate] as? Date, Date().timeIntervalSince(modified) < 5,
              let file = try? FileHandle(forReadingFrom: log) else { return nil }
        defer { try? file.close() }
        do {
            let end = try file.seekToEnd()
            let limit: UInt64 = 512 * 1024
            try file.seek(toOffset: end > limit ? end - limit : 0)
            let data = try file.read(upToCount: Int(limit)) ?? Data()
            return sample(String(decoding: data, as: UTF8.self))
        } catch { return nil }
    }

    static func sample(_ log: String) -> ViceMacTelemetry? {
        var ticks = Set<UInt64>()
        var shown: [UInt64: Int] = [:]
        for line in log.split(whereSeparator: \.isNewline) {
            if line.hasPrefix("pace32 tick "), let stamp = number("ns=", in: line) {
                ticks.insert(stamp)
            } else if line.hasPrefix("pace32 display "), let stamp = number("shown_ns=", in: line),
                      stamp > 0, let kind = number("fg=", in: line), kind <= 3 {
                shown[stamp] = max(Int(kind), shown[stamp] ?? 0)
            }
        }
        guard let end = shown.keys.max() else { return nil }
        let start = end > 8_000_000_000 ? end - 8_000_000_000 : 0
        let recent = shown.filter { $0.key >= start }
        let real = ticks.filter { (start...end).contains($0) }.sorted()
        guard let rendered = rate(real), let displayed = rate(recent.keys) else { return nil }
        let intervals = zip(real.dropFirst(), real).map { $0.0 - $0.1 }.sorted()
        let p95 = intervals[(95 * (intervals.count - 1)) / 100]
        return ViceMacTelemetry(renderedFPS: rendered, displayedFPS: displayed,
                                frameGeneration: (recent.values.max() ?? 0) + 1,
                                renderedP95Milliseconds: Double(p95) / 1_000_000)
    }

    private static func rate(_ timestamps: some Collection<UInt64>) -> Double? {
        guard let first = timestamps.min(), let last = timestamps.max(), last - first >= 1_000_000_000 else { return nil }
        return Double(timestamps.count - 1) * 1_000_000_000 / Double(last - first)
    }

    private static func number(_ prefix: String, in line: Substring) -> UInt64? {
        line.split(separator: " ").first { $0.hasPrefix(prefix) }
            .flatMap { UInt64($0.dropFirst(prefix.count)) }
    }
}
