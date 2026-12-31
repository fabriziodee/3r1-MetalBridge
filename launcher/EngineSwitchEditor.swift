import SwiftUI

struct EngineSwitchEditor: View {
    @ObservedObject var launcher: Launcher
    @Environment(\.dismiss) private var dismiss
    @State private var catalog: [EngineSwitch] = []
    @State private var search = ""
    @State private var selected: String?
    @State private var key = ""
    @State private var value = ""
    @State private var changedOnly = false

    private var overrides: [String: String] { launcher.settings.engineOverrides }
    private var advice: EngineSwitch? { catalog.first { $0.key == key } }
    private var valid: Bool {
        EngineSwitches.accepts(key, viceMac: launcher.settings.usesViceMac) && EngineSwitches.acceptsValue(value)
    }

    private var visibleKeys: [String] {
        if changedOnly {
            return overrides.keys.filter { matches($0) }.sorted()
        }
        let rows = catalog.filter { $0.matches(search) }.map(\.key)
        let extras = overrides.keys.filter { parameter in
            matches(parameter) && !catalog.contains { $0.key == parameter }
        }
        return (rows + extras).sorted()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(t("expert.title")).font(.title2.bold())
            HStack(alignment: .top, spacing: 18) {
                VStack(alignment: .leading, spacing: 9) {
                    TextField(t("expert.search"), text: $search)
                    Toggle(t("expert.modified"), isOn: $changedOnly)
                    List(visibleKeys, id: \.self, selection: $selected) { name in
                        HStack {
                            Text(name).font(.system(.caption, design: .monospaced))
                            Spacer(minLength: 4)
                            if overrides[name] != nil { Image(systemName: "slider.horizontal.3").accessibilityHidden(true) }
                        }.tag(name)
                    }
                }.frame(width: 350)

                ScrollView {
                    VStack(alignment: .leading, spacing: 13) {
                        editor
                        Divider()
                        DisclosureGroup(t("expert.effective")) {
                            VStack(alignment: .leading, spacing: 5) {
                                ForEach(launcher.resolvedLaunch.keys.sorted(), id: \.self) { name in
                                    Text("\(name)=\(launcher.resolvedLaunch[name] ?? "")")
                                        .font(.system(.caption, design: .monospaced)).textSelection(.enabled)
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(2)
                }
            }
            HStack {
                Text(t("expert.priority")).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button(t("button.done")) { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 830, height: 565)
        .onChange(of: selected) { _, name in
            guard let name else { return }
            key = name
            value = overrides[name] ?? launcher.resolvedLaunch[name] ?? ""
        }
        .task(id: launcher.settings.engine) {
            let engine = launcher.settings.engine
            let viceMac = launcher.settings.usesViceMac
            let loaded = await Task.detached(priority: .utility) {
                EngineSwitches.catalog(engine: engine, viceMac: viceMac)
            }.value
            if !Task.isCancelled { catalog = loaded }
        }
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 11) {
            TextField(t("expert.name"), text: $key)
                .font(.system(.body, design: .monospaced))
            if let advice {
                if advice.name != advice.key { Text(advice.name).font(.headline) }
                if !advice.summary.isEmpty { Text(advice.summary).font(.callout) }
                if !advice.default.isEmpty { LabeledContent(t("vice.default"), value: advice.default) }
                if let needs = advice.needs { Text(needs).foregroundStyle(.secondary).font(.caption) }
                if let effect = advice.effect { Text(effect).foregroundStyle(.secondary).font(.caption) }
            }
            if let passed = launcher.resolvedLaunch[key] {
                LabeledContent(t("expert.current")) {
                    Text(passed).textSelection(.enabled)
                }
            }
            HStack {
                TextField(t("expert.value"), text: $value).font(.system(.body, design: .monospaced))
                if let choices = advice?.choices, !choices.isEmpty {
                    Menu(t("expert.values")) {
                        ForEach(choices, id: \.self) { choice in
                            Button(choice) { value = choice }
                        }
                    }.fixedSize()
                }
            }
            HStack {
                Button(t("expert.apply")) { launcher.settings.engineOverrides[key] = value }
                    .disabled(!valid)
                Button(t("expert.remove")) {
                    launcher.settings.engineOverrides[key] = nil
                    value = ""
                }.disabled(overrides[key] == nil)
            }
        }
    }

    private func matches(_ name: String) -> Bool {
        search.isEmpty || name.localizedCaseInsensitiveContains(search)
            || catalog.first { $0.key == name }?.matches(search) == true
    }

    private func t(_ key: String) -> String { LanguageCatalog.text(key, language: launcher.language) }
}
