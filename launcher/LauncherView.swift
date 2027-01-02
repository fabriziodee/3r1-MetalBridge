import SwiftUI

private struct ViceMacLiveStatus: View {
    let log: URL
    let language: String
    @State private var telemetry: ViceMacTelemetry?

    var body: some View {
        Group {
            if let telemetry {
                let format = FloatingPointFormatStyle<Double>.number
                    .precision(.fractionLength(1)).locale(Locale(identifier: language))
                let factor = telemetry.frameGeneration > 1 ? "\(telemetry.frameGeneration)×" :
                    LanguageCatalog.text("option.off", language: language)
                VStack(alignment: .leading, spacing: 3) {
                    Text(LocalizedMessage("vice.telemetry", telemetry.renderedFPS.formatted(format),
                                          telemetry.displayedFPS.formatted(format), factor).text(language))
                        .font(.callout).monospacedDigit()
                    Text(LocalizedMessage("vice.frameBudget", telemetry.renderedP95Milliseconds.formatted(format),
                                          (1000.0 / 60).formatted(format)).text(language))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .task(id: log) {
            while !Task.isCancelled {
                let sample = await Task.detached(priority: .utility) { ViceMacTelemetry.read(log) }.value
                guard !Task.isCancelled else { break }
                telemetry = sample
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }
}

struct LauncherView: View {
    @StateObject private var launcher = Launcher()
    @State private var settingsPage = SettingsPage.graphics
    @State private var openExpertAfterSettings = false
    @State private var showPresetLibrary = false
    private let accent = Color(red: 0.47, green: 0.92, blue: 0.83)
    private let deep = Color(red: 0.035, green: 0.09, blue: 0.11)
    private let background = Color(red: 0.052, green: 0.068, blue: 0.083)
    private let surface = Color(red: 0.083, green: 0.105, blue: 0.123)
    private static let bridgeArtwork = Bundle.main.url(forResource: "BridgeAtNight", withExtension: "png")
        .flatMap { NSImage(contentsOf: $0) }

    private enum SettingsPage: String, CaseIterable {
        case graphics, controls, tools
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    navigation
                    hero
                    launchActions
                    HStack(alignment: .top, spacing: 16) {
                        setup
                        presetPanel.frame(width: 300)
                    }
                }
                .frame(maxWidth: 1110)
                .padding(.horizontal, 28)
                .padding(.vertical, 22)
                .frame(maxWidth: .infinity)
            }
            Divider()
            footer
                .frame(maxWidth: 1110)
                .padding(.horizontal, 28)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(surface.opacity(0.65))
        }
        .background(background)
        .frame(minWidth: 840, minHeight: 680)
        .preferredColorScheme(.dark)
        .tint(accent)
        .onAppear { launcher.refreshProfile() }
        .environment(\.locale, Locale(identifier: launcher.language))
        .sheet(isPresented: $launcher.showAdvanced, onDismiss: {
            if openExpertAfterSettings {
                openExpertAfterSettings = false
                launcher.showEngineSwitches = true
            }
        }) {
            if launcher.settings.usesViceMac { viceMacSheet } else { advancedSheet }
        }
        .sheet(isPresented: $launcher.showDetails) { detailsSheet }
        .sheet(isPresented: $launcher.showEngineSwitches) { EngineSwitchEditor(launcher: launcher) }
        .sheet(isPresented: $showPresetLibrary) { PresetLibrary(launcher: launcher) }
    }

    private var navigation: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable().interpolation(.high)
                .frame(width: 30, height: 30)
                .accessibilityHidden(true)
            Text("MetalBridge").font(.system(size: 16, weight: .semibold))
            Spacer()
            Picker(t("language.title"), selection: $launcher.preferredLanguage) {
                Text(t("language.system")).tag(LanguageCatalog.system)
                ForEach(LanguageCatalog.supported, id: \.self) { language in
                    Text(LanguageCatalog.nativeName(language)).tag(language)
                }
            }
            .labelsHidden()
            .fixedSize()
            .accessibilityLabel(t("language.title"))
            Button { launcher.showAdvanced = true } label: {
                Label(t("dashboard.settings"), systemImage: "gearshape")
            }
            .disabled(launcher.busy)
            .keyboardShortcut(",", modifiers: .command)
        }
        .controlSize(.small)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 7) {
                Label(rendererLabel, systemImage: "cpu")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(accent)
                Text(launcher.settings.hasCustomViceMacProfile ? t("dashboard.customProfile") :
                     presetName(launcher.settings.activePreset))
                    .font(.system(size: 33, weight: .semibold)).tracking(-1.1)
                    .lineLimit(2).minimumScaleFactor(0.75)
                    .accessibilityAddTraits(.isHeader)
            }
            HStack(alignment: .top, spacing: 22) {
                signal(t("hero.render"), sizeText(launcher.profile?.render), symbol: "square.dashed")
                signal(t("video.output"), sizeText(launcher.profile?.output), symbol: "display")
                if !launcher.settings.usesViceMac {
                    signal(
                        "Presentazione Metal",
                        launcher.profile == nil ? "—" :
                            (launcher.resolvedLaunch["VICTORY_PRESENT_RESOLUTION"] ?? "Retina"),
                        symbol: "rectangle.inset.filled"
                    )
                }
                if let profile = launcher.profile, let fg = profile.frameGeneration {
                    signal(t("advanced.framegen"), fg == "off" ? t("option.off") : "\(fg)×", symbol: "square.stack.3d.up")
                }
            }
            .padding(.vertical, 11)
            .padding(.horizontal, 13)
            .background(.black.opacity(0.32), in: RoundedRectangle(cornerRadius: 12))
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .background {
            GeometryReader { proxy in
                ZStack {
                    LinearGradient(colors: [deep, Color(red: 0.08, green: 0.22, blue: 0.25)],
                                   startPoint: .leading, endPoint: .trailing)
                    if let artwork = Self.bridgeArtwork {
                        Image(nsImage: artwork)
                            .resizable().scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .clipped()
                    }
                    LinearGradient(stops: [
                        .init(color: background.opacity(0.96), location: 0),
                        .init(color: background.opacity(0.82), location: 0.40),
                        .init(color: background.opacity(0.10), location: 1)
                    ], startPoint: .leading, endPoint: .trailing)
                }
                .accessibilityHidden(true)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18).strokeBorder(accent.opacity(0.20))
        }
        // The scaled artwork can extend outside the banner's visual bounds.
        .allowsHitTesting(false)
    }

    private func signal(_ label: String, _ value: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(label, systemImage: symbol).font(.caption).foregroundStyle(.white.opacity(0.77))
            Text(value).font(.system(size: 16, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white).monospacedDigit().lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }

    private func sizeText(_ size: String?) -> String {
        size?.replacingOccurrences(of: "x", with: " × ") ?? "—"
    }

    private var rendererLabel: String {
        guard !launcher.settings.engine.isEmpty else { return "MetalBridge · \(t("hero.metal"))" }
        let engine = launcher.settings.engineName
        guard let upscaler = launcher.profile?.upscaler else { return engine }
        let name = switch upscaler {
        case "metalfx": t("vice.metalfx")
        case "spatial": "MetalFX Spatial"
        case "fsr4-lite-rg": "FSR 4 Lite-RG"
        default: upscaler
        }
        return "\(engine) · \(name)"
    }

    private var launchActions: some View {
        HStack(spacing: 12) {
            Button { launcher.run(check: false) } label: {
                Label(t("button.play"), systemImage: "play.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(deep)
                    .background(LinearGradient(colors: [accent, Color(red: 0.37, green: 0.74, blue: 0.96)],
                                               startPoint: .leading, endPoint: .trailing),
                                in: RoundedRectangle(cornerRadius: 12))
                    .contentShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .opacity(launcher.busy || !launcher.settings.hasPaths ? 0.45 : 1)
            .disabled(launcher.busy || !launcher.settings.hasPaths)
            .keyboardShortcut(.defaultAction)

            if launcher.settings.usesViceMac {
                HStack(spacing: 9) {
                    Picker(t("benchmark.route"), selection: $launcher.settings.benchmarkRoute) {
                        Text("150 s").tag("standard")
                        Text("60 s").tag("short")
                    }
                    .labelsHidden()
                    .fixedSize()
                    .accessibilityLabel(t("benchmark.route"))
                    .disabled(launcher.busy)
                    Picker(t("benchmark.resolution"), selection: $launcher.settings.benchmarkOutput) {
                        Text("720p").tag("1280x720")
                        Text("1080p").tag("1920x1080")
                        Text("1800p").tag("3200x1800")
                    }
                    .labelsHidden()
                    .fixedSize()
                    .accessibilityLabel(t("benchmark.resolution"))
                    .disabled(launcher.busy)
                    Button { launcher.runBenchmark() } label: {
                        Label(t("benchmark.run"), systemImage: "flag.checkered")
                    }
                    .help(t("benchmark.help"))
                    .disabled(launcher.busy || !launcher.settings.hasPaths)
                }
                .controlSize(.regular)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(surface, in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.10))
                }
            } else {
                Button {
                    launcher.runBenchmark()
                } label: {
                    HStack {
                        Image(systemName: "flag.checkered")
                        Text("Rush Hour ARM64")
                        Spacer()
                        Text("150 s / 1080p")
                            .foregroundStyle(.secondary)
                    }
                    .padding(12)
                }
                .controlSize(.regular)
                .disabled(launcher.busy || !launcher.settings.hasPaths)
            }
        }
    }

    private var presetPanel: some View {
        panel {
            let active = launcher.settings.activePreset
            heading(t("preset.heading"))
            HStack(spacing: 10) {
                Image(systemName: active.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 31, height: 31)
                    .foregroundStyle(accent)
                    .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
                    .accessibilityHidden(true)
                Picker(t("preset.heading"), selection: Binding(
                    get: { launcher.settings.activePreset },
                    set: { launcher.settings.selectPreset($0) }
                )) {
                    ForEach(launcher.settings.availablePresets) { preset in
                        Text(presetName(preset)).tag(preset)
                    }
                }
                .labelsHidden()
                .accessibilityLabel(t("preset.heading"))
            }
            if !launcher.settings.hasCustomViceMacProfile {
                Text(t(active.subtitleKey))
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if active == .custom { customOptions }
            Button {
                showPresetLibrary = true
            } label: {
                Label(t("library.title"), systemImage: "square.stack")
            }
        }
        .disabled(launcher.busy)
    }

    private var setup: some View {
        panel {
            heading(t("launch.heading"))
            pathRow(launcher.settings.engine.isEmpty ? t("path.engine") : launcher.settings.engineName,
                    path: launcher.settings.engine, symbol: "gearshape.2", engine: true)
            engineActions.padding(.leading, 36)
            Divider()
            pathRow(t("path.game"), path: launcher.settings.game, symbol: "gamecontroller", engine: false)
            if !launcher.settings.usesViceMac {
                Divider()
                HStack(spacing: 12) {
                    Picker(t("input.heading"), selection: $launcher.settings.input) {
                        Text(t("input.controller")).tag("controller")
                        Text(t("input.mouse")).tag("mouse")
                    }
                    Picker(t("console.heading"), selection: $launcher.settings.console) {
                        Text("Series S").tag("series-s")
                        Text("Series X").tag("series-x")
                    }
                }
                .pickerStyle(.menu)
            }
        }
        .disabled(launcher.busy)
    }

    @ViewBuilder
    private var engineActions: some View {
        if launcher.settings.usesViceMac {
            if launcher.settings.rememberedARM64Engine != nil {
                Button(t("engine.use")) { launcher.useRememberedEngine(native: false) }
                    .controlSize(.small)
            } else {
                bundledEngineActions
            }
        } else if launcher.settings.rememberedNativeEngine != nil {
            Button(t("engine.useNative")) { launcher.useRememberedEngine(native: true) }
                .controlSize(.small)
        } else if launcher.settings.engine.isEmpty {
            bundledEngineActions
        }
    }

    @ViewBuilder
    private var bundledEngineActions: some View {
        if let bundled = BundledEngine.included, launcher.settings.engine != bundled.engineURL.path {
            HStack {
                Button(bundled.isPrepared ? t("engine.use") : t("engine.install")) {
                    launcher.configureEngine()
                }
                if !bundled.isPrepared {
                    Link(t("engine.appleToolkit"), destination: BundledEngine.toolkitPage).font(.caption)
                }
            }
            .controlSize(.small)
        }
    }

    private func pathRow(_ label: String, path: String, symbol: String, engine: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).frame(width: 24).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.subheadline.weight(.semibold))
                Text(path.isEmpty ? t("path.empty") :
                     engine ? t("engine.folderSelected") : URL(fileURLWithPath: path).lastPathComponent)
                    .font(.caption).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle).help(path)
            }
            Spacer(minLength: 6)
            Button(t("button.choose")) { launcher.choosePath(engine: engine) }
                .accessibilityLabel(engine ? t("path.chooseEngine") : t("path.chooseGame"))
        }
    }

    private var customOptions: some View {
        HStack(spacing: 14) {
            Picker(t("video.output"), selection: $launcher.settings.output) {
                Text("720p").tag("1280x720")
                Text("936p").tag("1664x936")
                Text("1080p").tag("1920x1080")
                Text("1440p").tag("2560x1440")
                Text("2160p").tag("3840x2160")
            }
            Picker(t("video.scale"), selection: $launcher.settings.render) {
                Text("50%").tag("0.5")
                Text("58%").tag("0.58")
                Text("67%").tag("0.666667")
                Text("75%").tag("0.75")
                Text("100%").tag("1")
            }
        }
        .pickerStyle(.menu)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 9) {
            if let preparation = launcher.shaderPreparation {
                shaderStatus(preparation)
            }
            if let log = launcher.viceMacLog {
                ViceMacLiveStatus(log: log, language: launcher.language)
            }
            HStack(spacing: 10) {
                if launcher.busy && launcher.shaderPreparation == nil {
                    ProgressView().controlSize(.small)
                } else if launcher.failure {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                }
                if launcher.shaderPreparation == nil || launcher.failure {
                    Text(launcher.status.text(launcher.language))
                        .font(.callout)
                        .foregroundStyle(launcher.failure ? Color.primary : Color.secondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                if launcher.canSkipShaders {
                    Button(t("shaders.skip")) { launcher.skipShaders() }
                }
                if launcher.benchmarkResultURL != nil {
                    Button(t("benchmark.result")) { launcher.showBenchmarkResult() }
                }
                if !launcher.everyLine.isEmpty {
                    Button(t("button.details")) { launcher.showDetails = true }
                }
                Button(t("button.check")) { launcher.run(check: true) }
                    .disabled(launcher.busy || !launcher.settings.hasPaths)
                Button { launcher.openFolder(logs: true) } label: {
                    Label(t("button.logs"), systemImage: "doc.text")
                }
            }
            .controlSize(.small)
        }
    }

    private func shaderStatus(_ preparation: ShaderPreparation) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .controlSize(.mini)
                    .accessibilityHidden(true)
                Text(launcher.status.text(launcher.language))
                    .font(.callout.weight(.medium))
            }
            Group {
                if let report = preparation.lastReport {
                    let format = IntegerFormatStyle<Int>(locale: Locale(identifier: launcher.language))
                    let message = LocalizedMessage("shaders.fileCount", report.completed.formatted(format),
                                                   report.total.formatted(format))
                    ProgressView(value: report.fractionCompleted) {
                        Text(message.text(launcher.language))
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ProgressView()
                        .accessibilityLabel(t("status.warmingShaders"))
                }
            }
            .progressViewStyle(.linear)
            .tint(accent)
            TimelineView(.periodic(from: preparation.startedAt, by: 1)) { context in
                let updatedAt = preparation.lastLogUpdate
                let quietFor = max(0, context.date.timeIntervalSince(updatedAt ?? preparation.startedAt))
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) {
                        shaderElapsed(preparation, at: context.date)
                        Spacer(minLength: 12)
                        shaderLogStatus(updatedAt: updatedAt, quietFor: quietFor)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        shaderElapsed(preparation, at: context.date)
                        shaderLogStatus(updatedAt: updatedAt, quietFor: quietFor)
                    }
                }
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
            }
        }
    }

    private func shaderElapsed(_ preparation: ShaderPreparation, at date: Date) -> some View {
        Text(LocalizedMessage("shaders.elapsed", shaderDuration(date.timeIntervalSince(preparation.startedAt)))
            .text(launcher.language))
    }

    private func shaderLogStatus(updatedAt: Date?, quietFor: TimeInterval) -> some View {
        let waiting = quietFor >= 60
        let message = switch (waiting, updatedAt) {
        case (true, _): LocalizedMessage("shaders.quiet", shaderDuration(quietFor))
        case (false, nil): LocalizedMessage("shaders.waiting")
        case (false, _): LocalizedMessage("shaders.updated", shaderDuration(quietFor))
        }
        return Text(message.text(launcher.language))
            .foregroundStyle(waiting ? Color.orange : Color.secondary)
    }

    private func shaderDuration(_ interval: TimeInterval) -> String {
        Duration.seconds(Int(max(0, interval))).formatted(
            .time(pattern: .hourMinuteSecond).locale(Locale(identifier: launcher.language))
        )
    }

    private var advancedSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            heading(t("advanced.heading"))
            Form {
                Picker(t("advanced.profile"), selection: $launcher.settings.variant) {
                    Text(t("advanced.standard")).tag("standard")
                    Text(t("advanced.stable")).tag("stable")
                    Text(t("advanced.diagnostics")).tag("diagnostics")
                }
                if launcher.settings.variant == "stable" {
                    Text(t("advanced.stableDescription"))
                        .font(.caption).foregroundStyle(.secondary)
                } else if launcher.settings.variant == "diagnostics" {
                    Text(t("advanced.diagnosticsDescription"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Picker(t("advanced.framegen"),
       selection: $launcher.settings.framegen) {
    Text("Off").tag("off")
    Text("Auto").tag("auto")
    Text("2x").tag("2")
    Text("3x").tag("3")
    Text("4x").tag("4")
}
.pickerStyle(.segmented)
                Toggle("HUD FPS", isOn: Binding(
                    get: {
                        launcher.settings.engineOverrides["VICTORY_METAL_FPS_OVERLAY"] != "0"
                    },
                    set: { value in
                        launcher.settings.engineOverrides["VICTORY_METAL_FPS_OVERLAY"] = value ? "1" : "0"
                    }
                ))

                Picker("Render resolution", selection: Binding(
                    get: {
                        launcher.settings.engineOverrides["VICTORY_FFX_SCALE"] ?? ""
                    },
                    set: { value in
                        launcher.settings.engineOverrides["VICTORY_FFX_SCALE"] = value.isEmpty ? nil : value
                    }
                )) {
                    Text("Auto").tag("")
                    ForEach(["896x504", "960x540", "1280x720", "1600x900", "1920x1080"], id: \.self) {
                        Text($0).tag($0)
                    }
                }

                Picker("Output motore", selection: Binding(
                    get: {
                        launcher.settings.engineOverrides["VICTORY_OUTPUT"] ?? ""
                    },
                    set: { value in
                        launcher.settings.engineOverrides["VICTORY_OUTPUT"] = value.isEmpty ? nil : value
                    }
                )) {
                    Text("Auto").tag("")
                    Text("720p").tag("1280x720")
                    Text("936p").tag("1664x936")
                    Text("1080p").tag("1920x1080")
                }

                Picker("Presentazione Metal", selection: Binding(
                    get: {
                        launcher.settings.engineOverrides["VICTORY_PRESENT_RESOLUTION"] ?? "retina"
                    },
                    set: { value in
                        launcher.settings.engineOverrides["VICTORY_PRESENT_RESOLUTION"] = value
                    }
                )) {
                    Text("Retina automatica").tag("retina")
                    Text("Full HD 1080p").tag("1920x1080")
                    Text("QHD 1440p").tag("2560x1440")
                    Text("4K UHD 2160p").tag("3840x2160")
                }

                Picker("Frame Generation FPS limit", selection: Binding(
                    get: {
                        launcher.settings.engineOverrides["VICTORY_FRAMEGEN_MAX"] ?? ""
                    },
                    set: { value in
                        launcher.settings.engineOverrides["VICTORY_FRAMEGEN_MAX"] = value.isEmpty ? nil : value
                    }
                )) {
                    Text("Auto").tag("")
                    ForEach(["30", "40", "60", "90", "120"], id: \.self) {
                        Text($0 + " FPS").tag($0)
                    }
                }

                triState(t("advanced.hdr"), selection: $launcher.settings.hdr)
                triState(t("advanced.dualsense"), selection: $launcher.settings.dualsense)
                    .disabled(launcher.settings.input == "mouse")
                Picker(t("advanced.shaderThreads"), selection: $launcher.settings.jobs) {
                    Text(t("advanced.automatic")).tag("")
                    ForEach(1...8, id: \.self) { Text(String($0)).tag(String($0)) }
                }
                Toggle(t("shaders.prepare"), isOn: $launcher.settings.prewarm)
                    .help(t("shaders.description"))
                bundledEngineActions
            }
            Text(t("advanced.hdrDescription"))
                .font(.caption).foregroundStyle(.secondary)
            HStack {
                Menu("Savegames") {
    Button("Import Savegame...") {
        launcher.manageSavegame(importing: true)
    }
    Button("Backup Current Save...") {
        launcher.manageSavegame(importing: false)
    }
    Button("Restore Savegame...") {
        launcher.manageSavegame(importing: true)
    }
    Divider()
    Button("Open Saves Folder...") {
        launcher.openGameSaves()
    }
}
.disabled(launcher.busy)
                Button(t("expert.title"), action: showExpertSettings)
                .disabled(launcher.settings.engine.isEmpty)
                Spacer()
                Button(t("button.done")) { launcher.showAdvanced = false }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 620)
    }

    private var viceMacSheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 16) {
                heading(t("dashboard.settings"))
                Spacer()
                Picker(t("dashboard.settings"), selection: $settingsPage) {
                    ForEach(SettingsPage.allCases, id: \.self) { page in
                        Text(t("dashboard.\(page.rawValue)")).tag(page)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 350)
            }
            .padding(18)
            Divider()
            Form {
                switch settingsPage {
                case .graphics:
                    vicePictureOptions
                    viceWorldOptions
                case .controls:
                    viceControlOptions
                    vicePeripheralOptions
                case .tools:
                    viceLaunchOptions
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .background(surface.opacity(0.60))
            Divider()
            HStack {
                Button(t("vice.reset")) {
                    var defaults = ViceMacOptions()
                    defaults.preset = launcher.settings.activePreset
                    launcher.settings.viceMac = defaults
                    launcher.settings.engineOverrides = [:]
                }
                Spacer()
                Button(t("button.done")) { launcher.showAdvanced = false }.keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 660, height: 570)
        .background(background)
    }

    private var vicePictureOptions: some View {
        Section(t("vice.picture")) {
            vicePicker("video.output", selection: $launcher.settings.viceMac.output,
                       choices: [("", t("vice.default")), ("1280x720", "720p"), ("1664x936", "936p"),
                                 ("1920x1080", "1080p"), ("2560x1440", "1440p"), ("3200x1800", "1800p"),
                                 ("3840x2160", "4K")])
            vicePicker("video.scale", selection: $launcher.settings.viceMac.scale,
                       choices: [("", t("vice.default"))] + ["44", "45", "50", "52", "58", "66"].map { ($0, "\($0)%") })
            vicePicker("vice.upscaler", selection: $launcher.settings.viceMac.upscaler,
                       choices: [("auto", t("vice.default")), ("metalfx", t("vice.metalfx")), ("fsr4", "FSR 4 Lite-RG")])
            LabeledContent(t("advanced.framegen")) {
                let canChoose4 = launcher.viceMacFG4 && launcher.settings.viceMac.upscaler != "fsr4"
                let show4 = canChoose4 || launcher.settings.viceMac.framegen == "4"
                vicePicker("advanced.framegen", selection: $launcher.settings.viceMac.framegen,
                           choices: [("auto", t("option.auto")), ("off", t("option.off")), ("2", "2×"), ("3", "3×")]
                           + (show4 ? [("4", "4×")] : []))
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(maxWidth: show4 ? 300 : 250)
            }
            Toggle(t("advanced.hdr"), isOn: $launcher.settings.viceMac.hdr)
            vicePicker("vice.anisotropy", selection: $launcher.settings.viceMac.aniso,
                       choices: [("", t("vice.default")), ("0", t("option.off"))] + ["2", "4", "8", "16"].map { ($0, "\($0)×") })
            vicePicker("vice.drawable", selection: $launcher.settings.viceMac.drawable,
                       choices: [("preset", t("vice.default")), ("output", t("video.output"))])
        }
    }

    private var viceWorldOptions: some View {
        Section(t("vice.world")) {
            let density = [("", t("vice.default")), ("0.20", "20%"), ("0.30", "30%"), ("0.40", "40%"),
                           ("0.50", "50%"), ("0.60", "60%"), ("0.75", "75%"), ("1.00", "100%")]
            vicePicker("vice.crowd", selection: $launcher.settings.viceMac.crowd, choices: density)
            vicePicker("vice.traffic", selection: $launcher.settings.viceMac.traffic, choices: density)
            vicePicker("vice.draw", selection: $launcher.settings.viceMac.draw, choices: density)
            vicePicker("vice.mips", selection: $launcher.settings.viceMac.mips,
                       choices: [("", t("vice.default"))] + ["0", "1", "2", "3"].map { ($0, $0) })
        }
    }

    private var viceControlOptions: some View {
        Section(t("dashboard.controls")) {
            vicePicker("vice.keymap", selection: $launcher.settings.viceMac.keymap,
                       choices: [("", t("vice.default")), ("pc", "PC"), ("playstation", "PlayStation"), ("xbox", "Xbox")])
            Toggle(t("vice.aim"), isOn: $launcher.settings.viceMac.aim)
        }
    }

    @ViewBuilder
    private var viceLaunchOptions: some View {
        Section(t("launch.heading")) {
            Toggle(t("vice.counter"), isOn: $launcher.settings.viceMac.counter)
            Toggle(t("shaders.prepare"), isOn: $launcher.settings.viceMac.prewarm)
            Toggle(t("advanced.diagnostics"), isOn: $launcher.settings.viceMac.diagnostics)
        }
        Section(t("dashboard.tools")) {
            Button { launcher.openFolder(logs: true) } label: {
                Label(t("button.logs"), systemImage: "doc.text")
            }
            Button { launcher.openEngineFolder() } label: {
                Label(t("engine.openFolder"), systemImage: "folder")
            }
            engineActions
            Button(action: showExpertSettings) {
                Label(t("expert.title"), systemImage: "list.bullet.rectangle")
            }
            .disabled(launcher.settings.engine.isEmpty)
        }
    }

    private var vicePeripheralOptions: some View {
        Section(t("peripherals.heading")) {
            triState(t("peripherals.pads"), selection: $launcher.settings.peripherals.pads)
            vicePicker("peripherals.xinputSlot", selection: $launcher.settings.peripherals.xinputSlot,
                       choices: [("auto", t("option.auto"))] + ["1", "2", "3", "4"].map { ($0, $0) })
            triState(t("peripherals.keys"), selection: $launcher.settings.peripherals.keys)
            triState(t("peripherals.mouse"), selection: $launcher.settings.peripherals.mouse)
            triState("DualSense", selection: $launcher.settings.peripherals.dualSense)
            triState(t("peripherals.rumble"), selection: $launcher.settings.peripherals.rumble)
            triState(t("peripherals.audio"), selection: $launcher.settings.peripherals.audio)
            LabeledContent(t("peripherals.bindings")) {
                if !launcher.settings.peripherals.controls.isEmpty {
                    Text(URL(fileURLWithPath: launcher.settings.peripherals.controls).lastPathComponent)
                        .lineLimit(1).truncationMode(.middle)
                    Button(t("vice.reset")) { launcher.settings.peripherals.controls = "" }
                }
                Button(t("button.choose")) { launcher.chooseControls() }
            }
        }
    }

    private func vicePicker(_ key: String, selection: Binding<String>, choices: [(String, String)]) -> some View {
        Picker(t(key), selection: selection) {
            ForEach(choices, id: \.0) { value, label in Text(label).tag(value) }
        }
    }

    private func showExpertSettings() {
        openExpertAfterSettings = true
        launcher.showAdvanced = false
    }

    private var detailsSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            heading(t("session.details"))
            ScrollView {
                Text(launcher.everyLine)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Button(t("button.logs")) { launcher.openFolder(logs: true) }
                Spacer()
                Button(t("button.done")) { launcher.showDetails = false }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(minWidth: 650, minHeight: 390)
    }

    private func triState(_ label: String, selection: Binding<String>) -> some View {
        Picker(label, selection: selection) {
            Text(t("option.auto")).tag("auto")
            Text(t("option.on")).tag("on")
            Text(t("option.off")).tag("off")
        }
    }

    private func presetName(_ preset: Preset) -> String {
        preset == .speed ? preset.name : t("preset.\(preset.rawValue).name")
    }

    private func t(_ key: String) -> String { LanguageCatalog.text(key, language: launcher.language) }

    private func heading(_ title: String) -> some View {
        Text(title).font(.system(size: 18, weight: .semibold))
            .accessibilityAddTraits(.isHeader)
    }

    private func panel<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 13, content: content)
            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(surface, in: RoundedRectangle(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13).strokeBorder(Color.primary.opacity(0.07))
            }
    }
}
