import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum Preset: String, CaseIterable, Codable, Identifiable {
    case speed, balanced, recommended, quality, custom
    case m1MaxQuality = "m1-max-quality"
    case m1MaxPerformance = "m1-max-performance"
    case m1MaxDetail = "m1-max-detail"
    case m1MaxNative = "m1-max-native"
    case viceMacStandard = "vicemac-standard"
    case siliconAuto = "silicon-auto"
    case siliconBase = "silicon-base"
    case siliconPro = "silicon-pro"
    case siliconMax = "silicon-max"
    case siliconUltra = "silicon-ultra"

    var id: String { rawValue }
    var name: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .speed: "bolt"
        case .balanced: "dial.medium"
        case .recommended: "star"
        case .quality: "viewfinder"
        case .custom: "slider.horizontal.3"
        case .m1MaxQuality: "cpu"
        case .m1MaxPerformance: "bolt"
        case .m1MaxDetail: "viewfinder"
        case .m1MaxNative: "speedometer"
        case .viceMacStandard: "dial.medium"
        case .siliconAuto: "wand.and.stars"
        case .siliconBase, .siliconPro, .siliconMax, .siliconUltra: "cpu"
        }
    }
    var subtitleKey: String { "preset.\(rawValue).description" }
    var isViceMac: Bool {
        switch self {
        case .speed, .balanced, .recommended, .quality, .custom: false
        default: true
        }
    }
}

struct ViceMacOptions: Codable {
    var preset: Preset = .siliconAuto
    var output = ""
    var scale = ""
    var upscaler = "auto"
    var framegen = "auto"
    var hdr = false
    var aniso = ""
    var crowd = ""
    var traffic = ""
    var draw = ""
    var mips = ""
    var drawable = "preset"
    var keymap = ""
    var aim = true
    var counter = true
    var diagnostics = false
    var prewarm = false

    var arguments: [String] {
        ["--preset", preset.rawValue, "--vice-output", output, "--vice-scale", scale,
         "--vice-upscaler", upscaler, "--vice-fg", framegen, "--hdr", hdr ? "on" : "off",
         "--vice-aniso", aniso, "--vice-crowd", crowd, "--vice-traffic", traffic, "--vice-draw", draw,
         "--vice-mips", mips, "--vice-drawable", drawable, "--vice-keymap", keymap,
         "--vice-aim", aim ? "1" : "0", "--vice-counter", counter ? "1" : "0",
         "--variant", diagnostics ? "diagnostics" : "standard", "--prewarm", prewarm ? "1" : "0"]
    }
}

struct PeripheralOptions: Codable {
    var pads = "auto"
    var xinputSlot = "auto"
    var keys = "auto"
    var mouse = "auto"
    var dualSense = "auto"
    var rumble = "auto"
    var audio = "auto"
    var controls = ""

    var arguments: [String] {
        ["--vice-pads", pads, "--vice-xinput-slot", xinputSlot, "--vice-keys", keys, "--vice-mouse", mouse,
         "--dualsense", dualSense, "--vice-rumble", rumble, "--vice-audio", audio,
         "--vice-controls", controls]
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
    private var viceMacOptions: ViceMacOptions?
    private var pickedViceMacPreset: Preset?
    private var viceMacProfiles: [Preset: ViceMacOptions]?
    private var viceMacOverrides: [Preset: [String: String]]?
    private var victoryOverrides: [String: String]?
    private var peripheralOptions: PeripheralOptions?
    private var selectedBenchmarkOutput: String?
    private var selectedBenchmarkRoute: String?
    private var lastNativeEngine: String?
    private var lastARM64Engine: String?

    static let legacyARM64Engine = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/ZverDVD/engine").path

    private static func isNativeEngine(_ path: String) -> Bool {
        !path.isEmpty && FileManager.default.isExecutableFile(atPath: path + "/tools/macos/repro-native.sh")
    }

    private static func isARM64Engine(_ path: String) -> Bool {
        !path.isEmpty && FileManager.default.fileExists(atPath: path + "/target/engine/engine.json")
    }

    var rememberedNativeEngine: String? {
        lastNativeEngine.flatMap { Self.isNativeEngine($0) ? $0 : nil }
    }

    var rememberedARM64Engine: String? {
        let bundled = BundledEngine.included.flatMap { $0.isPrepared ? $0.engineURL.path : nil }
        return [lastARM64Engine, bundled, Self.legacyARM64Engine].compactMap { $0 }.first(where: Self.isARM64Engine)
    }

    mutating func selectEngine(at path: String) {
        rememberEngine(at: engine)
        engine = path
        rememberEngine(at: engine)
    }

    private mutating func rememberEngine(at path: String) {
        if Self.isNativeEngine(path) {
            lastNativeEngine = path
        } else if Self.isARM64Engine(path) {
            lastARM64Engine = path
        }
    }

    var peripherals: PeripheralOptions {
        get { peripheralOptions ?? PeripheralOptions() }
        set { peripheralOptions = newValue }
    }

    var benchmarkOutput: String {
        get { selectedBenchmarkOutput ?? "1920x1080" }
        set { selectedBenchmarkOutput = newValue }
    }

    var benchmarkRoute: String {
        get { selectedBenchmarkRoute ?? "standard" }
        set { selectedBenchmarkRoute = newValue }
    }

    var viceMac: ViceMacOptions {
        get {
            let choice = pickedViceMacPreset ?? viceMacOptions?.preset ?? .siliconAuto
            if let options = viceMacProfiles?[choice] { return options }
            if let old = viceMacOptions, old.preset == choice { return old }
            var options = ViceMacOptions()
            options.preset = choice
            return options
        }
        set {
            pickedViceMacPreset = newValue.preset
            var profiles = viceMacProfiles ?? [:]
            profiles[newValue.preset] = newValue
            viceMacProfiles = profiles
        }
    }

    init() {
        let defaults = UserDefaults.standard
        let bundled = BundledEngine.included.flatMap { $0.isPrepared ? $0.engineURL.path : nil }
        engine = defaults.string(forKey: "engine") ?? bundled ??
            (Self.isARM64Engine(Self.legacyARM64Engine) ? Self.legacyARM64Engine : "")
        if let oldGame = defaults.string(forKey: "game"), FileManager.default.fileExists(atPath: oldGame) {
            game = oldGame
        }
        input = defaults.bool(forKey: "mouse") ? "mouse" : "controller"
    }

    var hasPaths: Bool { !engine.isEmpty && !game.isEmpty }

    var usesViceMac: Bool {
        Self.isNativeEngine(engine)
    }

    var engineName: String {
        usesViceMac ? "3r1 MetalBridge Native" : "3r1 MetalBridge ARM64"
    }

    var engineOverrides: [String: String] {
        get { (usesViceMac ? viceMacOverrides?[activePreset] : victoryOverrides) ?? [:] }
        set {
            if usesViceMac {
                var profiles = viceMacOverrides ?? [:]
                profiles[activePreset] = newValue
                viceMacOverrides = profiles
            } else { victoryOverrides = newValue }
        }
    }

    var benchmarkOverrides: [String: String] { viceMacOverrides?[.m1MaxNative] ?? [:] }

    var activePreset: Preset { usesViceMac ? viceMac.preset : (preset.isViceMac ? .speed : preset) }
    var hasCustomViceMacProfile: Bool {
        guard usesViceMac else { return false }
        var defaults = ViceMacOptions()
        defaults.preset = activePreset
        let current = viceMac
        return current.output != defaults.output || current.scale != defaults.scale
            || current.upscaler != defaults.upscaler || current.framegen != defaults.framegen
            || current.hdr != defaults.hdr || current.aniso != defaults.aniso
            || current.crowd != defaults.crowd || current.traffic != defaults.traffic
            || current.draw != defaults.draw || current.mips != defaults.mips
            || current.drawable != defaults.drawable || !engineOverrides.isEmpty
    }
    var availablePresets: [Preset] {
        Preset.allCases.filter { $0.isViceMac == usesViceMac }
    }

    mutating func selectPreset(_ preset: Preset) {
        if usesViceMac { pickedViceMacPreset = preset } else { self.preset = preset }
    }

    var arguments: [String] {
        if usesViceMac { return [engine, game, "controller"] + viceMac.arguments + peripherals.arguments }
        let wantsHDR = hdr == "on" || (hdr == "auto" && activePreset == .recommended)
        let display = NSScreen.screens.first
        let capableDisplay = (display?.maximumPotentialExtendedDynamicRangeColorComponentValue ?? 1) >= 2.5
        let manifest = URL(fileURLWithPath: engine).appendingPathComponent("target/engine/engine.json")
        let data = try? Data(contentsOf: manifest)
        let json = data.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        let capableEngine = (json?["knows"] as? [String])?.contains("hdr") == true
        return [engine, game, input, "--preset", activePreset.rawValue, "--console", console,
                "--hdr", wantsHDR && capableDisplay && capableEngine ? "on" : "off",
                "--framegen", framegen, "--dualsense", input == "mouse" ? "off" : dualsense, "--variant", variant,
                "--output", output, "--render", render,
                "--prewarm", prewarm ? "1" : "0", "--jobs", jobs]
    }
}

struct ProfilePreview: Equatable {
    let output: String
    let render: String
    let upscaler: String?
    let frameGeneration: String?
}

final class Launcher: ObservableObject {
    private static let presetStorageKey = "launcher-saved-presets"
    @Published var savedPresets: [LaunchPreset] {
        didSet {
            if let data = try? JSONEncoder().encode(savedPresets) {
                UserDefaults.standard.set(data, forKey: Self.presetStorageKey)
            }
        }
    }

    @Published var settings: Settings {
        didSet {
            if let data = try? JSONEncoder().encode(settings) {
                UserDefaults.standard.set(data, forKey: "launcher-settings")
            }
            refreshProfile()
        }
    }
    @Published var preferredLanguage = LanguageCatalog.initialPreference {
        didSet { UserDefaults.standard.set(preferredLanguage, forKey: LanguageCatalog.preferenceKey) }
    }
    var language: String { LanguageCatalog.resolve(preferredLanguage) }
    @Published var showAdvanced = false
    @Published var showEngineSwitches = false
    @Published var showDetails = false
    @Published private(set) var profile: ProfilePreview?
    @Published private(set) var resolvedLaunch: [String: String] = [:]
    @Published private(set) var viceMacFG4 = false
    @Published private(set) var everyLine = ""
    @Published private(set) var status = LocalizedMessage("status.selectPaths")
    @Published private(set) var shaderPreparation: ShaderPreparation?
    @Published private(set) var viceMacLog: URL?
    @Published private(set) var benchmarkResultURL: URL?
    @Published private(set) var failure = false
    @Published private(set) var busy = false
    @Published private(set) var canSkipShaders = false
    private var skipURL: URL?
    private var shaderLogURL: URL?
    private var job: Process?
    private var previewRevision = 0

    private enum Operation {
        case check, play, benchmark, setup(BundledEngine)

        var initialStatus: String {
            switch self {
            case .check: "status.checking"
            case .play: "status.preparing"
            case .benchmark: "benchmark.preparing"
            case .setup: "engine.checking"
            }
        }
    }

    init() {
        let data = UserDefaults.standard.data(forKey: "launcher-settings")
        settings = data.flatMap { try? JSONDecoder().decode(Settings.self, from: $0) } ?? Settings()
        let presets = UserDefaults.standard.data(forKey: Self.presetStorageKey)
        savedPresets = presets.flatMap { try? JSONDecoder().decode([LaunchPreset].self, from: $0) } ?? []
        status = LocalizedMessage(settings.hasPaths ? "status.ready" : "status.selectPaths")
    }

    func choosePath(engine: Bool) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = engine
        panel.canChooseFiles = !engine
        panel.allowsMultipleSelection = false
        if !engine, let windowsExecutable = UTType(filenameExtension: "exe") {
            panel.allowedContentTypes = [windowsExecutable]
        }
        panel.prompt = LanguageCatalog.text("button.select", language: language)
        let path = engine ? settings.engine : settings.game
        if !path.isEmpty {
            let previous = URL(fileURLWithPath: path, isDirectory: engine)
            panel.directoryURL = engine ? previous : previous.deletingLastPathComponent()
        }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if engine { settings.selectEngine(at: url.path) } else { settings.game = url.path }
        failure = false
        status = LocalizedMessage(settings.hasPaths ? "status.ready" : "status.selectPaths")
    }

    func configureEngine() {
        guard !busy, let bundled = BundledEngine.included else { return }
        if bundled.isPrepared {
            selectPreparedEngine(bundled)
            return
        }
        guard let installer = Bundle.main.url(forResource: "engine-setup", withExtension: "sh") else {
            showError(LocalizedMessage("error.engineBundleMissing"))
            return
        }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        if let dmg = UTType(filenameExtension: "dmg") { panel.allowedContentTypes = [dmg] }
        panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        panel.message = LanguageCatalog.text("engine.chooseToolkit", language: language)
        panel.prompt = LanguageCatalog.text("engine.install", language: language)
        guard panel.runModal() == .OK, let toolkit = panel.url else { return }
        start(installer, arguments: [toolkit.path], operation: .setup(bundled), workspace: nil)
    }

    private func selectPreparedEngine(_ bundled: BundledEngine) {
        settings.selectEngine(at: bundled.engineURL.path)
        failure = false
        status = LocalizedMessage("engine.ready")
    }

    func useRememberedEngine(native: Bool) {
        guard !busy, let path = native ? settings.rememberedNativeEngine : settings.rememberedARM64Engine else { return }
        settings.selectEngine(at: path)
        failure = false
        status = LocalizedMessage(settings.hasPaths ? "status.ready" : "status.selectPaths")
    }

    func refreshProfile() {
        previewRevision += 1
        guard let script, !settings.engine.isEmpty else {
            profile = nil
            resolvedLaunch = [:]
            viceMacFG4 = false
            return
        }
        let revision = previewRevision
        let args = ["inspect"] + settings.arguments
        let switches = settings.engineOverrides
        let viceMac = settings.usesViceMac
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let task = Process()
            let output = Pipe()
            task.executableURL = URL(fileURLWithPath: "/bin/bash")
            task.arguments = [script.path] + args
            task.standardOutput = output
            task.standardError = FileHandle.nullDevice
            var workspace: URL?
            defer { if let workspace { try? FileManager.default.removeItem(at: workspace) } }
            var result: ProfilePreview?
            var resolved: [String: String] = [:]
            do {
                if !switches.isEmpty {
                    let folder = try EngineSwitches.workspace()
                    workspace = folder
                    let file = try EngineSwitches.write(switches, to: folder, viceMac: viceMac)
                    task.arguments? += ["--switches-file", file.path]
                }
                try task.run()
                let data = output.fileHandleForReading.readDataToEndOfFile()
                task.waitUntilExit()
                let lines = String(decoding: data, as: UTF8.self).split(separator: "\n")
                let columns = lines.first?.split(separator: "\t") ?? []
                if task.terminationStatus == 0, [3, 5].contains(columns.count) {
                    result = ProfilePreview(output: String(columns[0]), render: String(columns[1]),
                                            upscaler: columns.count == 5 ? String(columns[3]) : nil,
                                            frameGeneration: columns.count == 5 ? String(columns[4]) : nil)
                    for line in lines.dropFirst() {
                        let pair = line.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                        if pair.count == 2 { resolved[String(pair[0])] = String(pair[1]) }
                    }
                }
            } catch {}
            let preview = result
            let quad = resolved.removeValue(forKey: "METALBRIDGE_VICE_FG4") == "1"
            let launch = resolved
            DispatchQueue.main.async { [weak self] in
                guard let self, self.previewRevision == revision else { return }
                self.profile = preview
                self.resolvedLaunch = launch
                self.viceMacFG4 = quad
            }
        }
    }

    private var script: URL? { Bundle.main.url(forResource: "metalbridge", withExtension: "sh") }

    func run(check: Bool) {
        run(check ? .check : .play, arguments: [check ? "check" : "play"] + settings.arguments,
            switches: settings.engineOverrides, canSkip: !check && settings.prewarm && !settings.usesViceMac)
    }

    func runBenchmark() {
        if !settings.usesViceMac {
            run(.benchmark, arguments: [
                "benchmark-arm64",
                settings.engine,
                settings.game,
                "controller"
            ], switches: [:], canSkip: false)
            return
        }
        run(.benchmark, arguments: ["benchmark", settings.engine, settings.game, "controller",
                                     "--benchmark-output", settings.benchmarkOutput, "--benchmark-route", settings.benchmarkRoute],
            switches: settings.benchmarkOverrides, canSkip: false)
    }

    func chooseControls() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [UTType(filenameExtension: "ini") ?? .plainText]
        if panel.runModal() == .OK, let url = panel.url {
            settings.peripherals.controls = url.path
        }
    }

    private func run(_ operation: Operation, arguments: [String], switches: [String: String], canSkip: Bool) {
        guard !busy, settings.hasPaths else { return }
        guard let script else { showError(LocalizedMessage("error.scriptMissing")); return }
        var args = arguments
        var workspace: URL?
        if canSkip || !switches.isEmpty {
            do {
                let temporary = try EngineSwitches.workspace()
                workspace = temporary
                if !switches.isEmpty {
                    let file = try EngineSwitches.write(switches, to: temporary, viceMac: settings.usesViceMac)
                    args += ["--switches-file", file.path]
                }
                if canSkip {
                    let skip = temporary.appendingPathComponent("skip-shaders")
                    skipURL = skip
                    args += ["--skip-file", skip.path]
                }
            } catch {
                if let workspace { try? FileManager.default.removeItem(at: workspace) }
                showError(LocalizedMessage("error.system", error.localizedDescription))
                return
            }
        }
        start(script, arguments: args, operation: operation, workspace: workspace)
    }

    private func start(_ script: URL, arguments: [String], operation: Operation, workspace: URL?) {
        let task = Process()
        let pipe = Pipe()
        task.executableURL = URL(fileURLWithPath: "/bin/bash")
        task.arguments = [script.path] + arguments
        task.environment = ProcessInfo.processInfo.environment.merging(["METALBRIDGE_UI": "1"]) { _, app in app }
        task.standardOutput = pipe
        task.standardError = pipe
        do {
            try task.run()
        } catch {
            if let workspace { try? FileManager.default.removeItem(at: workspace) }
            skipURL = nil
            showError(LocalizedMessage("error.system", error.localizedDescription))
            return
        }
        job = task
        busy = true
        LaunchDelegate.running = true
        failure = false
        shaderPreparation = nil
        shaderLogURL = nil
        canSkipShaders = false
        everyLine = ""
        if case .benchmark = operation { benchmarkResultURL = nil }
        status = LocalizedMessage(operation.initialStatus)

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
                    for line in lines where line.hasPrefix("METALBRIDGE_STATUS\t") ||
                        line.hasPrefix("forjavi-play: ") || line.hasPrefix("ForjaVI ") || line.hasPrefix("STEP ") ||
                        line.hasPrefix("PHASE ") || line.hasPrefix("PROGRESS ") {
                        let update = String(line)
                        DispatchQueue.main.async { [weak self] in self?.updateStatus(update) }
                    }
                } else if pending.count > 32768 { pending.removeAll(keepingCapacity: true) }
            }
            task.waitUntilExit()
            if let temporary { try? FileManager.default.removeItem(at: temporary) }
            let text = String(decoding: tail, as: UTF8.self)
            let code = task.terminationStatus
            DispatchQueue.main.async { [weak self] in self?.finish(operation: operation, code: code, text: text) }
        }
    }

    private func updateStatus(_ line: String) {
        if line == "PHASE loading" {
            status = LocalizedMessage("benchmark.loading")
        } else if line.hasPrefix("PROGRESS ") {
            let fields = line.split(separator: " ")
            if fields.count == 3, let elapsed = Int(fields[1]), let total = Int(fields[2]), (0...max(0, total)).contains(elapsed) {
                status = LocalizedMessage("benchmark.progress", String(elapsed), String(total))
            }
        } else if line.hasPrefix("STEP ") {
            switch line.split(separator: " ").dropFirst().first {
            case "1", "2": status = LocalizedMessage("engine.checking")
            case "3": status = LocalizedMessage("engine.unpacking")
            case "4": status = LocalizedMessage("engine.addingToolkit")
            case "5": status = LocalizedMessage("engine.testing")
            default: break
            }
        } else if line.hasPrefix("forjavi-play: translating the shaders before") {
            canSkipShaders = skipURL != nil
            shaderPreparation = ShaderPreparation(startedAt: .now, logURL: shaderLogURL)
            status = LocalizedMessage("status.warmingShaders")
        } else if line.hasPrefix("forjavi-play: shaders: "),
                  let report = ShaderPreparation.ContainerReport(line) {
            shaderPreparation?.lastReport = report
        } else if line.contains("translate ahead:") {
            shaderPreparation = nil
            canSkipShaders = false
            if line.contains("FAILED") || line.contains("STOPPED") || line.contains("not begun") {
                status = LocalizedMessage("status.shadersIncomplete")
            } else if line.contains("skipped") {
                status = LocalizedMessage("status.shadersSkipped")
            } else {
                status = LocalizedMessage("status.shadersDone")
            }
        } else if line.hasPrefix("ForjaVI ") {
            shaderLogURL = ShaderPreparation.progressLog(from: line)
            status = LocalizedMessage("status.started")
        } else if line.hasPrefix("METALBRIDGE_STATUS\tstatus.viceMacLog\t") {
            let log = line.dropFirst("METALBRIDGE_STATUS\tstatus.viceMacLog\t".count)
            viceMacLog = URL(fileURLWithPath: String(log))
            status = LocalizedMessage("status.launching")
        } else if let message = driverMessage(line, type: "STATUS") {
            status = message
        }
    }

    func skipShaders() {
        guard canSkipShaders, let skipURL else { return }
        do {
            try Data().write(to: skipURL, options: .atomic)
            canSkipShaders = false
            status = LocalizedMessage("status.skippingShaders")
        } catch { showError(LocalizedMessage("error.system", error.localizedDescription)) }
    }

    private func finish(operation: Operation, code: Int32, text: String) {
        job = nil
        busy = false
        LaunchDelegate.running = false
        shaderPreparation = nil
        shaderLogURL = nil
        viceMacLog = nil
        canSkipShaders = false
        skipURL = nil
        let lines = text.split(whereSeparator: \.isNewline).map(String.init)
        everyLine = lines.filter { !$0.hasPrefix("METALBRIDGE_") }.joined(separator: "\n")
        if code == 0 {
            switch operation {
            case .check: status = LocalizedMessage("status.checked")
            case .play: status = LocalizedMessage("status.finished")
            case .benchmark: readBenchmarkResult(lines)
            case .setup(let bundled): selectPreparedEngine(bundled)
            }
        } else {
            var message = lines.reversed().lazy.compactMap { self.driverMessage($0, type: "ERROR") }.first
            if message == nil, case .setup = operation {
                let upstream = lines.last { $0.hasPrefix("ERROR ") }
                switch upstream {
                case "ERROR toolkit", "ERROR toolkit_old":
                    message = LocalizedMessage("error.toolkitInvalid")
                case "ERROR running":
                    message = LocalizedMessage("error.sessionExists")
                default:
                    message = LocalizedMessage("error.engineSetupFailed")
                }
            }
            showError(message ?? LocalizedMessage("error.launchFailed", String(code)))
        }
    }

    private func readBenchmarkResult(_ lines: [String]) {
        let prefix = "Result saved: "
        let directory = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/3r1 MetalBridge/Benchmarks").resolvingSymlinksInPath()
        guard let line = lines.last(where: { $0.hasPrefix(prefix) }) else {
            showError(LocalizedMessage("error.benchmarkFailed"))
            return
        }
        let url = URL(fileURLWithPath: String(line.dropFirst(prefix.count))).resolvingSymlinksInPath()
        guard url.path.hasPrefix(directory.path + "/"), url.lastPathComponent == "result.json",
              let data = try? Data(contentsOf: url),
              let report = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              report["valid"] as? Bool == true, let fps = report["fps"] as? Double, fps.isFinite, fps > 0 else {
            showError(LocalizedMessage("error.benchmarkFailed"))
            return
        }
        benchmarkResultURL = url
        let fpsText = String(format: "%.2f", locale: Locale(identifier: language), fps)
        if report["comparable"] as? Bool != true {
            status = LocalizedMessage("benchmark.disturbed", fpsText)
        } else if let windows = report["windows"] as? [String: Any], let gpu = windows["gpu_ms_mean"] as? Double, gpu.isFinite {
            status = LocalizedMessage("benchmark.score", fpsText, String(format: "%.1f", locale: Locale(identifier: language), gpu))
        } else {
            status = LocalizedMessage("benchmark.fps", fpsText)
        }
    }

    func showBenchmarkResult() {
        if let url = benchmarkResultURL { NSWorkspace.shared.activateFileViewerSelecting([url]) }
    }


    private func chooseSaveDirectory(_ title: String) -> URL? {
        let panel = NSOpenPanel()
        panel.title = title
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false

        return panel.runModal() == .OK ? panel.url : nil
    }

    private func saveAlert(_ title: String, _ message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.runModal()
    }

    private var persistentSaveDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/3r1 MetalBridge/MultiFrame-Persistent/saves")
    }

    private func validSaveDirectory(_ url: URL) -> Bool {
        let fm = FileManager.default

        guard let root = try? url.resourceValues(
            forKeys: [.isDirectoryKey, .isSymbolicLinkKey]
        ), root.isDirectory == true,
           root.isSymbolicLink != true else { return false }

        guard let entries = fm.enumerator(
            at: url,
            includingPropertiesForKeys: [
                .isDirectoryKey,
                .isSymbolicLinkKey,
                .isRegularFileKey
            ]
        ) else { return false }

        var found = false

        for case let item as URL in entries {
            guard let values = try? item.resourceValues(
                forKeys: [
                    .isDirectoryKey,
                    .isSymbolicLinkKey,
                    .isRegularFileKey
                ]
            ) else { return false }

            if values.isSymbolicLink == true {
                return false
            }

            if values.isDirectory != true &&
               values.isRegularFile != true {
                return false
            }

            let relative = String(
                item.path.dropFirst(url.path.count + 1)
            )

            let parts = relative.split(separator: "/")

            if parts.count >= 4,
               parts[0] == "0009000000000001",
               parts[1].lowercased() ==
                   "00000000-0000-0000-0000-00007952987a",
               parts[2].hasPrefix("SARC"),
               values.isRegularFile == true {
                found = true
            }
        }

        return found
    }

    func openGameSaves() {
        guard !busy else { return }

        if let folder = chooseSaveDirectory(
            "Select your game saves directory"
        ) {
            NSWorkspace.shared.open(folder)
        }
    }

    private func verifySaveCopy(
        _ source: URL, _ destination: URL
    ) throws {
        guard validSaveDirectory(source),
              validSaveDirectory(destination) else {
            throw NSError(
                domain: "MetalBridge.Savegame",
                code: 10,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Invalid savegame structure."
                ]
            )
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/diff")
        process.arguments = ["-qr", source.path, destination.path]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            throw NSError(
                domain: "MetalBridge.Savegame",
                code: 11,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Savegame copy verification failed."
                ]
            )
        }
    }

    private func gameProcessActive() -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        process.arguments = ["-if", "victory\\.exe|winmac\\.exe"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus != 1
        } catch {
            return true
        }
    }

    private func acquireSaveLock(_ url: URL) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/shlock")
        process.arguments = [
            "-f", url.path,
            "-p", String(ProcessInfo.processInfo.processIdentifier)
        ]

        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            return false
        }
    }

    func manageSavegame(importing: Bool) {
        guard !busy else { return }

        guard !gameProcessActive() else {
            saveAlert("Game running",
                "Close the game before managing savegames.")
            return
        }

        let saveLock = persistentSaveDirectory
            .deletingLastPathComponent()
            .appendingPathComponent("savegame.lock")

        guard acquireSaveLock(saveLock) else {
            saveAlert("Savegames busy",
                "Another MetalBridge session is using the saves.")
            return
        }

        defer {
            try? FileManager.default.removeItem(at: saveLock)
        }

        guard !gameProcessActive() else {
            saveAlert("Game running",
                "Close the game before continuing.")
            return
        }

        let fm = FileManager.default

        guard let source = chooseSaveDirectory(
            importing ? "Select savegame to import or restore"
                      : "Select current game saves"
        ) else { return }

        guard validSaveDirectory(source) else {
            saveAlert("Invalid savegame",
                "No SARC save files were found.")
            return
        }

        let backupRoot = fm.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/3r1 MetalBridge/SaveBackups")

        let stamp = UUID().uuidString
        let backup = backupRoot.appendingPathComponent(stamp)

        do {
            try fm.createDirectory(
                at: backupRoot,
                withIntermediateDirectories: true
            )

            if !importing {
                try fm.copyItem(at: source, to: backup)
                try verifySaveCopy(source, backup)
                saveAlert("Backup completed", backup.path)
                return
            }

            let destination = persistentSaveDirectory

            guard destination.standardizedFileURL.path ==
                  destination.resolvingSymlinksInPath().path else {
                saveAlert("Unsafe destination",
                    "The persistent saves path contains a symbolic link.")
                return
            }

            guard validSaveDirectory(destination) else {
                saveAlert("Invalid destination",
                    "Select an existing game saves directory.")
                return
            }

            let src = source.resolvingSymlinksInPath()
            let dst = destination.resolvingSymlinksInPath()

            guard src != dst,
                !src.path.hasPrefix(dst.path + "/"),
                !dst.path.hasPrefix(src.path + "/") else {
                saveAlert("Invalid selection",
                    "Source and destination must be separate.")
                return
            }

            let confirm = NSAlert()
            confirm.messageText = "Import savegame?"
            confirm.informativeText =
                "Close the game completely before continuing. " +
                "Your current saves will be backed up first."
            confirm.addButton(withTitle: "Import")
            confirm.addButton(withTitle: "Cancel")

            guard confirm.runModal() == .alertFirstButtonReturn
                else { return }

            guard !gameProcessActive() else {
                saveAlert("Game running",
                    "Import cancelled to protect your saves.")
                return
            }

            try fm.copyItem(at: dst, to: backup)
            try verifySaveCopy(dst, backup)

            let parent = dst.deletingLastPathComponent()
            let staged = parent.appendingPathComponent(
                ".save-import-" + stamp
            )
            let previous = parent.appendingPathComponent(
                ".save-previous-" + stamp
            )

            try fm.copyItem(at: src, to: staged)
            try verifySaveCopy(src, staged)

            guard validSaveDirectory(staged) else {
                try? fm.removeItem(at: staged)
                throw NSError(domain: "MetalBridge.Savegame",
                    code: 1)
            }

            try fm.moveItem(at: dst, to: previous)

            do {
                try fm.moveItem(at: staged, to: dst)
            } catch {
                let importError = error

                do {
                    try fm.moveItem(at: previous, to: dst)
                } catch {
                    throw NSError(
                        domain: "MetalBridge.Savegame",
                        code: 12,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "Automatic rollback failed. " +
                                "Previous saves: " + previous.path +
                                " | Verified backup: " + backup.path
                        ]
                    )
                }

                throw importError
            }

            saveAlert("Savegame imported",
                "Backup: " + backup.path +
                "\nPrevious saves: " + previous.path)

        } catch {
            saveAlert("Savegame operation failed",
                error.localizedDescription)
        }
    }

    func openFolder(logs: Bool) {
        let component = logs ? "Library/Logs/3r1 MetalBridge" : "Library/Application Support/3r1 MetalBridge"
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(component)
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            NSWorkspace.shared.open(url)
        } catch { showError(LocalizedMessage("error.system", error.localizedDescription)) }
    }

    func openEngineFolder() {
        guard !settings.engine.isEmpty else { return }
        NSWorkspace.shared.open(URL(fileURLWithPath: settings.engine, isDirectory: true))
    }

    private func driverMessage(_ line: String, type: String) -> LocalizedMessage? {
        let fields = line.split(separator: "\t", maxSplits: 2, omittingEmptySubsequences: false)
        guard fields.count >= 2, fields[0] == "METALBRIDGE_\(type)" else { return nil }
        return fields.count == 3 ? LocalizedMessage(String(fields[1]), String(fields[2])) :
            LocalizedMessage(String(fields[1]))
    }

    private func showError(_ message: LocalizedMessage) {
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
        let saved = UserDefaults.standard.string(forKey: LanguageCatalog.preferenceKey) ?? LanguageCatalog.system
        let language = LanguageCatalog.resolve(saved)
        alert.messageText = LanguageCatalog.text("quit.title", language: language)
        alert.informativeText = LanguageCatalog.text("quit.message", language: language)
        alert.addButton(withTitle: LanguageCatalog.text("button.done", language: language))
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
        .defaultSize(width: 990, height: 725)
        .windowResizability(.contentMinSize)
    }
}
