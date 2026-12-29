import Foundation

struct BundledEngine: Decodable {
    let directory: String
    let archive: String

    static let included: BundledEngine? = {
        guard let metadata = Bundle.main.url(forResource: "engine-package", withExtension: "plist"),
              let data = try? Data(contentsOf: metadata),
              let package = try? PropertyListDecoder().decode(Self.self, from: data),
              let resources = Bundle.main.resourceURL,
              FileManager.default.fileExists(atPath: resources.appendingPathComponent(package.archive).path)
        else { return nil }
        return package
    }()

    static let toolkitPage = URL(string: "https://developer.apple.com/games/game-porting-toolkit/")!

    private var installation: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/3r1 MetalBridge/Engines")
            .appendingPathComponent(directory, isDirectory: true)
    }

    var engineURL: URL { installation.appendingPathComponent("engine", isDirectory: true) }

    var isPrepared: Bool {
        let files = FileManager.default
        let paths = [
            engineURL.appendingPathComponent("target/engine/engine.json"),
            engineURL.appendingPathComponent("target/wine-arm64/lib/external/D3DMetal.framework"),
            installation.appendingPathComponent("prefix/system.reg")
        ]
        return paths.allSatisfy { files.fileExists(atPath: $0.path) } &&
            files.isExecutableFile(atPath: engineURL.appendingPathComponent("target/wine-arm64/bin/wine").path)
    }
}
