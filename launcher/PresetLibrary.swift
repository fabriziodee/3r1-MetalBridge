import SwiftUI
import UniformTypeIdentifiers

struct PresetLibrary: View {
    @ObservedObject var launcher: Launcher
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var selection: UUID?
    @State private var error: String?

    private var selected: LaunchPreset? {
        launcher.savedPresets.first { $0.id == selection }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(t("library.title")).font(.title2.bold())
            HStack {
                TextField(t("library.name"), text: $name)
                Button(t("library.save")) {
                    let preset = LaunchPreset(name: name, settings: launcher.settings)
                    guard preset.isNamed else { return }
                    launcher.savedPresets.append(preset)
                    selection = preset.id
                    name = ""
                }
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || name.count > 80)
            }
            List(launcher.savedPresets, selection: $selection) { preset in
                VStack(alignment: .leading) {
                    Text(preset.name)
                    Text(preset.base == .speed ? preset.base.name : t("preset.\(preset.base.rawValue).name"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                .tag(preset.id)
            }
            if let selected {
                if selected.base.isViceMac != launcher.settings.usesViceMac {
                    Text(t("library.engineMismatch")).font(.caption).foregroundStyle(.secondary)
                }
                DisclosureGroup(t("library.parameters")) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(selected.parameters.keys.sorted(), id: \.self) { key in
                                Text("\(key)=\(selected.parameters[key] ?? "")")
                                    .font(.system(.caption, design: .monospaced))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 82)
                }
                .disabled(selected.parameters.isEmpty)
            }
            HStack {
                Button(t("library.import"), action: importPreset)
                Button(t("library.export"), action: exportPreset).disabled(selected == nil)
                Button(t("library.remove")) {
                    launcher.savedPresets.removeAll { $0.id == selection }
                    selection = nil
                }
                .disabled(selected == nil)
                Spacer()
                Button(t("library.apply")) {
                    guard let selected else { return }
                    var settings = launcher.settings
                    selected.apply(to: &settings)
                    launcher.settings = settings
                    dismiss()
                }
                .disabled(selected?.base.isViceMac != launcher.settings.usesViceMac)
                Button(t("button.done")) { dismiss() }
            }
            Link(t("library.community"), destination: URL(string:
                "https://github.com/fabriziodee/3r1-MetalBridge/tree/main/presets/community")!)
                .font(.caption)
        }
        .padding(22)
        .frame(width: 615, height: 420)
        .alert(t("library.fileError"), isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) {
            Button(t("button.done")) { error = nil }
        } message: {
            Text(error ?? "")
        }
    }

    private func importPreset() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let file = panel.url else { return }
        do {
            let size = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize
            guard let size, size <= 65_536 else { throw CocoaError(.fileReadTooLarge) }
            let preset = try LaunchPreset.read(data: Data(contentsOf: file))
            launcher.savedPresets.append(preset)
            selection = preset.id
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func exportPreset() {
        guard let selected else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "MetalBridge-preset.json"
        guard panel.runModal() == .OK, let file = panel.url else { return }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(selected.portable).write(to: file, options: .atomic)
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func t(_ key: String) -> String { LanguageCatalog.text(key, language: launcher.language) }
}
