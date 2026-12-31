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
    private let accent = Color(red: 0.39, green: 0.87, blue: 0.76)
    private let deep = Color(red: 0.045, green: 0.09, blue: 0.10)

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    hero
                    HStack(alignment: .top, spacing: 22) {
                        presets.frame(width: 248)
                        setup.frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(24)
            }
            Divider()
            footer.padding(.horizontal, 24).padding(.vertical, 16)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .frame(minWidth: 850, minHeight: 700)
        .onAppear { launcher.refreshProfile() }
        .environment(\.locale, Locale(identifier: launcher.language))
        .sheet(isPresented: $launcher.showAdvanced) {
            if launcher.settings.usesViceMac { viceMacSheet } else { advancedSheet }
        }
        .sheet(isPresented: $launcher.showDetails) { detailsSheet }
        .sheet(isPresented: $launcher.showEngineSwitches) { EngineSwitchEditor(launcher: launcher) }
    }

    private var hero: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                Text("3r1 MetalBridge")
                    .font(.system(size: 36, weight: .semibold)).tracking(-1.6)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Label(t("hero.metal"), systemImage: "cpu")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(accent)
            }
            Spacer(minLength: 0)
            HStack(spacing: 0) {
                signal(t("hero.render"), sizeText(launcher.profile?.render))
                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(accent.opacity(0.65))
                    .padding(.horizontal, 16)
                signal(t("video.output"), sizeText(launcher.profile?.output))
            }
            .padding(.vertical, 15).padding(.horizontal, 19)
            .background(.white.opacity(0.065), in: RoundedRectangle(cornerRadius: 13))
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 19)
                .fill(LinearGradient(colors: [deep, Color(red: 0.06, green: 0.24, blue: 0.24)],
                                     startPoint: .bottomLeading, endPoint: .topTrailing))
        }
    }

    private func signal(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.caption).foregroundStyle(.white.opacity(0.7))
            Text(value).font(.system(size: 16, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private func sizeText(_ size: String?) -> String {
        size?.replacingOccurrences(of: "x", with: " × ") ?? "—"
    }

    private var presets: some View {
        VStack(alignment: .leading, spacing: 8) {
            heading(t("preset.heading"))
                .padding(.bottom, 3)
            ForEach(launcher.settings.availablePresets) { preset in
                presetButton(preset)
            }
        }
        .disabled(launcher.busy)
    }

    private func presetButton(_ preset: Preset) -> some View {
        let selected = launcher.settings.activePreset == preset
        return Button {
            if !selected { launcher.settings.selectPreset(preset) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: preset.symbol)
                    .font(.system(size: 17, weight: .medium))
                    .frame(width: 34, height: 34)
                    .foregroundStyle(selected ? deep : Color.primary)
                    .background(selected ? accent : Color.primary.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 9))
                VStack(alignment: .leading, spacing: 2) {
                    Text(presetName(preset)).font(.system(size: 14, weight: .semibold))
                    Text(t(preset.subtitleKey)).font(.caption).foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                if selected { Image(systemName: "checkmark").font(.caption.weight(.semibold)) }
            }
            .padding(.vertical, 9).padding(.horizontal, 10)
            .background(selected ? accent.opacity(0.19) : Color.primary.opacity(0.035),
                        in: RoundedRectangle(cornerRadius: 11))
            .overlay {
                RoundedRectangle(cornerRadius: 11)
                    .strokeBorder(selected ? accent.opacity(0.75) : Color.primary.opacity(0.06), lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 11))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(presetName(preset))
        .accessibilityHint(t(preset.subtitleKey))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var setup: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                heading(t("launch.heading"))
                Spacer(minLength: 10)
                Picker(t("language.title"), selection: $launcher.preferredLanguage) {
                    Text(t("language.system")).tag(LanguageCatalog.system)
                    ForEach(LanguageCatalog.supported, id: \.self) { language in
                        Text(LanguageCatalog.nativeName(language)).tag(language)
                    }
                }
                .fixedSize()
                .accessibilityLabel(t("language.title"))
            }
            panel {
                pathRow(launcher.settings.usesViceMac ? "ViceMac · Rosetta" : t("path.engine"),
                        path: launcher.settings.engine, symbol: "gearshape.2", engine: true)
                if let bundled = BundledEngine.included, launcher.settings.engine != bundled.engineURL.path {
                    HStack {
                        Button(bundled.isPrepared ? t("engine.use") : t("engine.install")) {
                            launcher.configureEngine()
                        }
                        if !bundled.isPrepared {
                            Link(t("engine.appleToolkit"), destination: BundledEngine.toolkitPage)
                        }
                    }
                    .controlSize(.small)
                    .padding(.leading, 36)
                }
                Divider()
                pathRow(t("path.game"), path: launcher.settings.game, symbol: "gamecontroller", engine: false)
                if !launcher.settings.usesViceMac {
                    Divider()
                    HStack(spacing: 14) {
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
            if launcher.settings.activePreset == .custom {
                panel { customOptions }
            }
            if launcher.settings.usesViceMac {
                if let profile = launcher.profile, let upscaler = profile.upscaler, let fg = profile.frameGeneration {
                    let name = switch upscaler {
                    case "metalfx": t("vice.metalfx")
                    case "spatial": "MetalFX Spatial"
                    case "fsr4-lite-rg": "FSR 4 Lite-RG"
                    default: upscaler
                    }
                    let frames = fg == "off" ? t("option.off") : "\(fg)×"
                    Text("\(name) · \(t("advanced.framegen")) \(frames)")
                        .font(.callout).foregroundStyle(.secondary)
                }
                HStack {
                    Button { launcher.showAdvanced = true } label: {
                        Label(t("advanced.heading"), systemImage: "slider.horizontal.3")
                    }
                    if launcher.viceMacApp != nil {
                        Button(t("vice.open")) { launcher.openViceMac() }
                    }
                }.buttonStyle(.link)
            } else {
                panel {
                    HStack(spacing: 10) {
                        Image(systemName: "sparkle").font(.system(size: 18)).frame(width: 24)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(t("shaders.prepare")).font(.subheadline.weight(.semibold))
                            Text(t("shaders.description"))
                                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Toggle(t("shaders.prepare"), isOn: $launcher.settings.prewarm)
                            .labelsHidden().toggleStyle(.switch)
                            .accessibilityLabel(t("shaders.prepare"))
                    }
                }
                Button { launcher.showAdvanced = true } label: {
                    Label(t("advanced.heading"), systemImage: "slider.horizontal.3")
                }
                .buttonStyle(.link)
            }
            if !launcher.settings.engine.isEmpty {
                Button { launcher.showEngineSwitches = true } label: {
                    Label(t("expert.title"), systemImage: "list.bullet.rectangle")
                }.buttonStyle(.link)
            }
        }
        .disabled(launcher.busy)
    }

    private func pathRow(_ label: String, path: String, symbol: String, engine: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).frame(width: 24).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.subheadline.weight(.semibold))
                Text(path.isEmpty ? t("path.empty") : path)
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
        VStack(alignment: .leading, spacing: 10) {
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
                Button(t("button.logs")) { launcher.openFolder(logs: true) }
                if !launcher.everyLine.isEmpty {
                    Button(t("button.details")) { launcher.showDetails = true }
                }
                if launcher.settings.usesViceMac {
                    Picker(t("benchmark.resolution"), selection: $launcher.settings.benchmarkOutput) {
                        Text("720p").tag("1280x720")
                        Text("1080p").tag("1920x1080")
                        Text("1800p").tag("3200x1800")
                    }
                    .labelsHidden().fixedSize()
                    .accessibilityLabel(t("benchmark.resolution"))
                    .disabled(launcher.busy)
                    Button(t("benchmark.run")) { launcher.runBenchmark() }
                        .help(t("benchmark.help"))
                        .disabled(launcher.busy || !launcher.settings.hasPaths)
                }
                if launcher.benchmarkResultURL != nil {
                    Button(t("benchmark.result")) { launcher.showBenchmarkResult() }
                }
                Button(t("button.check")) { launcher.run(check: true) }
                    .disabled(launcher.busy || !launcher.settings.hasPaths)
                Button { launcher.run(check: false) } label: {
                    Label(t("button.play"), systemImage: "play.fill").padding(.horizontal, 6)
                }
                .buttonStyle(.borderedProminent).tint(deep)
                .disabled(launcher.busy || !launcher.settings.hasPaths)
                .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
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
                triState(t("advanced.framegen"), selection: $launcher.settings.framegen)
                triState(t("advanced.hdr"), selection: $launcher.settings.hdr)
                triState(t("advanced.dualsense"), selection: $launcher.settings.dualsense)
                    .disabled(launcher.settings.input == "mouse")
                Picker(t("advanced.shaderThreads"), selection: $launcher.settings.jobs) {
                    Text(t("advanced.automatic")).tag("")
                    ForEach(1...8, id: \.self) { Text(String($0)).tag(String($0)) }
                }
            }
            Text(t("advanced.hdrDescription"))
                .font(.caption).foregroundStyle(.secondary)
            HStack {
                Button(t("button.saves")) { launcher.openFolder(logs: false) }
                Spacer()
                Button(t("button.done")) { launcher.showAdvanced = false }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
    }

    private var viceMacSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            heading(t("advanced.heading") + " · ViceMac")
            Form {
                vicePictureOptions
                viceWorldOptions
                vicePeripheralOptions
                viceLaunchOptions
            }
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
        }
        .padding(24)
        .frame(width: 520, height: 640)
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
            vicePicker("advanced.framegen", selection: $launcher.settings.viceMac.framegen,
                       choices: [("auto", t("vice.default")), ("off", t("option.off")), ("2", "2×"), ("3", "3×")])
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

    private var viceLaunchOptions: some View {
        Section(t("launch.heading")) {
            vicePicker("vice.keymap", selection: $launcher.settings.viceMac.keymap,
                       choices: [("", t("vice.default")), ("pc", "PC"), ("playstation", "PlayStation"), ("xbox", "Xbox")])
            Toggle(t("vice.aim"), isOn: $launcher.settings.viceMac.aim)
            Toggle(t("vice.counter"), isOn: $launcher.settings.viceMac.counter)
            Toggle(t("shaders.prepare"), isOn: $launcher.settings.viceMac.prewarm)
            Toggle(t("advanced.diagnostics"), isOn: $launcher.settings.viceMac.diagnostics)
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
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13).strokeBorder(Color.primary.opacity(0.07))
            }
    }
}
