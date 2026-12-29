import SwiftUI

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
        .sheet(isPresented: $launcher.showAdvanced) { advancedSheet }
        .sheet(isPresented: $launcher.showDetails) { detailsSheet }
    }

    private var hero: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                Text("3r1 MetalBridge")
                    .font(.system(size: 36, weight: .semibold)).tracking(-1.6)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Label("Metal nativo · Apple Silicon", systemImage: "cpu")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(accent)
            }
            Spacer(minLength: 0)
            HStack(spacing: 0) {
                signal("Rendering", sizeText(launcher.profile?.render))
                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(accent.opacity(0.65))
                    .padding(.horizontal, 16)
                signal("Uscita video", sizeText(launcher.profile?.output))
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
            heading("Preset grafico")
                .padding(.bottom, 3)
            ForEach(Preset.allCases) { preset in
                presetButton(preset)
            }
        }
        .disabled(launcher.busy)
    }

    private func presetButton(_ preset: Preset) -> some View {
        let selected = launcher.settings.preset == preset
        return Button {
            launcher.settings.preset = preset
        } label: {
            HStack(spacing: 12) {
                Image(systemName: preset.symbol)
                    .font(.system(size: 17, weight: .medium))
                    .frame(width: 34, height: 34)
                    .foregroundStyle(selected ? deep : Color.primary)
                    .background(selected ? accent : Color.primary.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 9))
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.name).font(.system(size: 14, weight: .semibold))
                    Text(preset.subtitle).font(.caption).foregroundStyle(.secondary)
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
        .accessibilityLabel(preset.name)
        .accessibilityHint(preset.subtitle)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var setup: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("Avvio")
            panel {
                pathRow("Motore VIctory", path: launcher.settings.engine, symbol: "gearshape.2", engine: true)
                Divider()
                pathRow("Eseguibile del gioco", path: launcher.settings.game, symbol: "gamecontroller", engine: false)
                Divider()
                HStack(spacing: 14) {
                    Picker("Comandi", selection: $launcher.settings.input) {
                        Text("Controller").tag("controller")
                        Text("Mouse e tastiera").tag("mouse")
                    }
                    Picker("Console", selection: $launcher.settings.console) {
                        Text("Series S").tag("series-s")
                        Text("Series X").tag("series-x")
                    }
                }
                .pickerStyle(.menu)
            }
            if launcher.settings.preset == .custom {
                panel { customOptions }
            }
            panel {
                HStack(spacing: 10) {
                    Image(systemName: "sparkle").font(.system(size: 18)).frame(width: 24)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Prepara gli shader prima di giocare").font(.subheadline.weight(.semibold))
                        Text("Traduci gli shader in anticipo e riusa la cache agli avvii successivi.")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Toggle("Prepara gli shader prima di giocare", isOn: $launcher.settings.prewarm)
                        .labelsHidden().toggleStyle(.switch)
                        .accessibilityLabel("Prepara gli shader prima di giocare")
                }
            }
            Button { launcher.showAdvanced = true } label: {
                Label("Impostazioni avanzate", systemImage: "slider.horizontal.3")
            }
            .buttonStyle(.link)
        }
        .disabled(launcher.busy)
    }

    private func pathRow(_ label: String, path: String, symbol: String, engine: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).frame(width: 24).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.subheadline.weight(.semibold))
                Text(path.isEmpty ? "Da selezionare" : path)
                    .font(.caption).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle).help(path)
            }
            Spacer(minLength: 6)
            Button("Scegli…") { launcher.choosePath(engine: engine) }
                .accessibilityLabel(engine ? "Scegli motore VIctory" : "Scegli eseguibile del gioco")
        }
    }

    private var customOptions: some View {
        HStack(spacing: 14) {
            Picker("Uscita video", selection: $launcher.settings.output) {
                Text("720p").tag("1280x720")
                Text("936p").tag("1664x936")
                Text("1080p").tag("1920x1080")
                Text("1440p").tag("2560x1440")
                Text("2160p").tag("3840x2160")
            }
            Picker("Scala interna", selection: $launcher.settings.render) {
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
            if let progress = launcher.progress { ProgressView(value: progress) }
            HStack(spacing: 10) {
                if launcher.busy && launcher.progress == nil {
                    ProgressView().controlSize(.small)
                } else if launcher.failure {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                }
                Text(launcher.status)
                    .font(.callout)
                    .foregroundStyle(launcher.failure ? Color.primary : Color.secondary)
                    .lineLimit(2)
                Spacer(minLength: 8)
                if launcher.canSkipShaders {
                    Button("Salta shader") { launcher.skipShaders() }
                }
                Button("Apri log") { launcher.openFolder(logs: true) }
                if !launcher.everyLine.isEmpty {
                    Button("Dettagli") { launcher.showDetails = true }
                }
                Button("Verifica") { launcher.run(check: true) }
                    .disabled(launcher.busy || !launcher.settings.hasPaths)
                Button { launcher.run(check: false) } label: {
                    Label("Gioca", systemImage: "play.fill").padding(.horizontal, 6)
                }
                .buttonStyle(.borderedProminent).tint(deep)
                .disabled(launcher.busy || !launcher.settings.hasPaths)
                .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
        }
    }

    private var advancedSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            heading("Impostazioni avanzate")
            Form {
                Picker("Profilo avanzato", selection: $launcher.settings.variant) {
                    Text("Standard").tag("standard")
                    Text("Stable").tag("stable")
                    Text("Diagnostics").tag("diagnostics")
                }
                if launcher.settings.variant == "stable" {
                    Text("Stable usa lo stesso insieme di opzioni del profilo standard di ZverDVD.")
                        .font(.caption).foregroundStyle(.secondary)
                } else if launcher.settings.variant == "diagnostics" {
                    Text("Registra nei log i tempi CPU, GPU e delle code di rendering.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                triState("Generazione fotogrammi", selection: $launcher.settings.framegen)
                triState("HDR", selection: $launcher.settings.hdr)
                triState("Funzioni DualSense", selection: $launcher.settings.dualsense)
                    .disabled(launcher.settings.input == "mouse")
                Picker("Thread per gli shader", selection: $launcher.settings.jobs) {
                    Text("Automatico").tag("")
                    ForEach(1...8, id: \.self) { Text(String($0)).tag(String($0)) }
                }
            }
            Text("HDR richiede uno schermo e un motore compatibili.")
                .font(.caption).foregroundStyle(.secondary)
            HStack {
                Button("Dati e salvataggi") { launcher.openFolder(logs: false) }
                Spacer()
                Button("Fine") { launcher.showAdvanced = false }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
    }

    private var detailsSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            heading("Dettagli della sessione")
            ScrollView {
                Text(launcher.everyLine)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Button("Apri log") { launcher.openFolder(logs: true) }
                Spacer()
                Button("Fine") { launcher.showDetails = false }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(minWidth: 650, minHeight: 390)
    }

    private func triState(_ label: String, selection: Binding<String>) -> some View {
        Picker(label, selection: selection) {
            Text("Auto").tag("auto")
            Text("Attivo").tag("on")
            Text("Disattivo").tag("off")
        }
    }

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
