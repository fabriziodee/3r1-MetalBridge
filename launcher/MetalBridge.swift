import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum Preset: String, CaseIterable, Codable, Identifiable {
    case speed, balanced, recommended, quality, custom

    var id: String { rawValue }
    var name: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .speed: "bolt"
        case .balanced: "dial.medium"
        case .recommended: "star"
        case .quality: "viewfinder"
        case .custom: "slider.horizontal.3"
        }
    }
    var subtitle: String {
        switch self {
        case .speed: "Priorità alla fluidità"
        case .balanced: "Carico grafico moderato"
        case .recommended: "Adattato alla memoria del Mac"
        case .quality: "Più definizione a schermo"
        case .custom: "Risoluzione e scala manuali"
        }
    }
}

struct Settings: Codable {
    var preset: Preset = .speed
    var engine = ""
    var game = ""
    var input = "controller"
    var console = "series-s"
    var hdr = "auto"
    var framegen = "auto"
    var dualsense = "auto"
    var variant = "standard"
    var output = "1664x936"
    var render = "0.666667"
    var prewarm = false
    var jobs = ""

    init() {
        let local = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/ZverDVD/engine").path
        let defaults = UserDefaults.standard
        engine = defaults.string(forKey: "engine") ??
            (FileManager.default.fileExists(atPath: local + "/target/engine/engine.json") ? local : "")
        if let oldGame = defaults.string(forKey: "game"), FileManager.default.fileExists(atPath: oldGame) {
            game = oldGame
        }
        input = defaults.bool(forKey: "mouse") ? "mouse" : "controller"
    }

    var hasPaths: Bool { !engine.isEmpty && !game.isEmpty }

    var arguments: [String] {
        let wantsHDR = hdr == "on" || (hdr == "auto" && preset == .recommended)
        let display = NSScreen.screens.first
        let capableDisplay = (display?.maximumPotentialExtendedDynamicRangeColorComponentValue ?? 1) >= 2.5
        let manifest = URL(fileURLWithPath: engine).appendingPathComponent("target/engine/engine.json")
        let data = try? Data(contentsOf: manifest)
        let json = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        let capableEngine = (json?["knows"] as? [String])?.contains("hdr") == true
        return [engine, game, input, "--preset", preset.rawValue, "--console", console,
                "--hdr", wantsHDR && capableDisplay && capableEngine ? "on" : "off",
                "--framegen", framegen, "--dualsense", input == "mouse" ? "off" : dualsense, "--variant", variant,
                "--output", output, "--render", render,
                "--prewarm", prewarm ? "1" : "0", "--jobs", jobs]
    }
}

struct ProfilePreview: Equatable {
    let output: String
    let render: String
}

final class Launcher: ObservableObject {
    @Published var settings: Settings {
        didSet {
            if let data = try? JSONEncoder().encode(settings) {
                UserDefaults.standard.set(data, forKey: "launcher-settings")
            }
            refreshProfile()
        }
    }
    @Published var showAdvanced = false
    @Published var showDetails = false
    @Published private(set) var profile: ProfilePreview?
    @Published private(set) var everyLine = ""
    @Published private(set) var status = ""
    @Published private(set) var progress: Double?
    @Published private(set) var failure = false
    @Published private(set) var busy = false
    @Published private(set) var canSkipShaders = false
    private var skipURL: URL?
    private var job: Process?
    private var previewRevision = 0

    init() {
        let data = UserDefaults.standard.data(forKey: "launcher-settings")
        settings = data.flatMap { try? JSONDecoder().decode(Settings.self, from: $0) } ?? Settings()
        status = settings.hasPaths ? "Pronto per la verifica." : "Seleziona il motore e l’eseguibile del gioco."
    }

    func choosePath(engine: Bool) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = engine
        panel.canChooseFiles = !engine
        panel.allowsMultipleSelection = false
        if !engine, let windowsExecutable = UTType(filenameExtension: "exe") {
            panel.allowedContentTypes = [windowsExecutable]
        }
        panel.prompt = "Seleziona"
        let path = engine ? settings.engine : settings.game
        if !path.isEmpty {
            let previous = URL(fileURLWithPath: path, isDirectory: engine)
            panel.directoryURL = engine ? previous : previous.deletingLastPathComponent()
        }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if engine { settings.engine = url.path } else { settings.game = url.path }
        failure = false
        status = settings.hasPaths ? "Pronto per la verifica." : "Seleziona il motore e l’eseguibile del gioco."
    }

    func refreshProfile() {
        guard let script, !settings.engine.isEmpty else { profile = nil; return }
        previewRevision += 1
        let revision = previewRevision
        let args = ["describe"] + settings.arguments
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let task = Process()
            let output = Pipe()
            task.executableURL = URL(fileURLWithPath: "/bin/bash")
            task.arguments = [script.path] + args
            task.standardOutput = output
            task.standardError = FileHandle.nullDevice
            var result: ProfilePreview?
            if (try? task.run()) != nil {
                let data = output.fileHandleForReading.readDataToEndOfFile()
                task.waitUntilExit()
                let columns = String(decoding: data, as: UTF8.self).split(separator: "\t")
                if task.terminationStatus == 0, columns.count == 3 {
                    result = ProfilePreview(output: String(columns[0]), render: String(columns[1]))
                }
            }
            let preview = result
            DispatchQueue.main.async { [weak self] in
                guard let self, self.previewRevision == revision else { return }
                self.profile = preview
            }
        }
    }

    private var script: URL? { Bundle.main.url(forResource: "metalbridge", withExtension: "sh") }

    func run(check: Bool) {
        guard !busy, settings.hasPaths else { return }
        guard let script else { showError("Lo script manca dall’app."); return }
        let task = Process()
        let pipe = Pipe()
        var args = [check ? "check" : "play"] + settings.arguments
        var workspace: URL?
        if !check && settings.prewarm {
            let temporary = FileManager.default.temporaryDirectory
                .appendingPathComponent("metalbridge-launch.\(UUID().uuidString)", isDirectory: true)
            do {
                try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: false,
                                                        attributes: [.posixPermissions: 0o700])
            } catch { showError(error.localizedDescription); return }
            workspace = temporary
            skipURL = temporary.appendingPathComponent("skip-shaders")
            args += ["--skip-file", temporary.appendingPathComponent("skip-shaders").path]
        }
        task.executableURL = URL(fileURLWithPath: "/bin/bash")
        task.arguments = [script.path] + args
        task.standardOutput = pipe
        task.standardError = pipe
        do {
            try task.run()
        } catch {
            if let workspace { try? FileManager.default.removeItem(at: workspace) }
            skipURL = nil
            showError(error.localizedDescription)
            return
        }
        job = task
        busy = true
        LaunchDelegate.running = true
        failure = false
        progress = nil
        canSkipShaders = false
        everyLine = ""
        status = check ? "Verifica in corso…" : "Preparazione della sessione…"

        let temporary = workspace
        DispatchQueue.global(qos: .utility).async { [weak self] in
            var tail = Data()
            var pending = Data()
            while let chunk = try? pipe.fileHandleForReading.read(upToCount: 4096), !chunk.isEmpty {
                tail.append(chunk)
                if tail.count > 32768 { tail.removeFirst(tail.count - 32768) }
                pending.append(chunk)
                if let newline = pending.lastIndex(of: 10) {
                    let lines = String(decoding: pending[...newline], as: UTF8.self).split(whereSeparator: \.isNewline)
                    pending.removeSubrange(...newline)
                    if !check {
                        for line in lines where line.hasPrefix("MetalBridge: ") || line.hasPrefix("forjavi-play: ") || line.hasPrefix("ForjaVI ") {
                            let update = String(line)
                            DispatchQueue.main.async { [weak self] in self?.updateStatus(update) }
                        }
                    }
                } else if pending.count > 32768 { pending.removeAll(keepingCapacity: true) }
            }
            task.waitUntilExit()
            if let temporary { try? FileManager.default.removeItem(at: temporary) }
            let text = String(decoding: tail, as: UTF8.self)
            let code = task.terminationStatus
            DispatchQueue.main.async { [weak self] in self?.finish(check: check, code: code, text: text) }
        }
    }

    private func updateStatus(_ line: String) {
        if line.contains("translating the shaders before") {
            canSkipShaders = skipURL != nil
            progress = nil
            status = "Preparazione anticipata degli shader…"
        } else if line.hasPrefix("forjavi-play: shaders: ") {
            let detail = line.dropFirst("forjavi-play: shaders: ".count)
            if let range = detail.range(of: #"[0-9]+%"#, options: .regularExpression),
               let percentage = Double(detail[range].dropLast()) {
                progress = min(1, percentage / 100)
            }
            status = "Preparazione shader · \(detail)"
        } else if line.contains("translate ahead:") {
            progress = nil
            canSkipShaders = false
            if line.contains("FAILED") || line.contains("STOPPED") || line.contains("not begun") {
                status = "Preparazione incompleta. Il gioco tradurrà gli shader rimanenti."
            } else if line.contains("skipped") {
                status = "Preparazione saltata. Avvio del gioco…"
            } else {
                status = "Preparazione shader terminata. Avvio del gioco…"
            }
        } else if line.hasPrefix("ForjaVI ") {
            status = "Sessione avviata. Il primo caricamento può richiedere alcuni minuti."
        } else if line.hasPrefix("MetalBridge: ") {
            status = String(line.dropFirst("MetalBridge: ".count))
        }
    }

    func skipShaders() {
        guard canSkipShaders, let skipURL else { return }
        do {
            try Data().write(to: skipURL, options: .atomic)
            canSkipShaders = false
            status = "Interruzione della preparazione degli shader…"
        } catch { showError(error.localizedDescription) }
    }

    private func finish(check: Bool, code: Int32, text: String) {
        job = nil
        busy = false
        LaunchDelegate.running = false
        progress = nil
        canSkipShaders = false
        skipURL = nil
        everyLine = text
        if code == 0 {
            status = check ? "Configurazione verificata." : "Sessione terminata."
        } else {
            showError(text.split(whereSeparator: \.isNewline).last.map(String.init) ?? "Operazione interrotta (codice \(code)).")
        }
    }

    func openFolder(logs: Bool) {
        let component = logs ? "Library/Logs/3r1 MetalBridge" : "Library/Application Support/3r1 MetalBridge"
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(component)
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            NSWorkspace.shared.open(url)
        } catch { showError(error.localizedDescription) }
    }

    private func showError(_ message: String) {
        failure = true
        status = message
    }
}

final class LaunchDelegate: NSObject, NSApplicationDelegate {
    static var running = false
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard Self.running else { return .terminateNow }
        let alert = NSAlert()
        alert.messageText = "Sessione in corso"
        alert.informativeText = "Chiudi il gioco o attendi il controllo prima di uscire."
        alert.runModal()
        sender.windows.first?.makeKeyAndOrderFront(nil)
        return .terminateCancel
    }
}

@main
struct MetalBridgeApp: App {
    @NSApplicationDelegateAdaptor(LaunchDelegate.self) private var delegate

    var body: some Scene {
        Window("3r1 MetalBridge", id: "launcher") {
            LauncherView()
        }
        .defaultSize(width: 940, height: 720)
        .windowResizability(.contentMinSize)
    }
}
