import AppKit

final class MetalBridge: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let settings = UserDefaults.standard
    private let enginePath = NSTextField(labelWithString: "")
    private let gamePath = NSTextField(labelWithString: "")
    private let status = NSTextField(wrappingLabelWithString: "")
    private let controls = NSPopUpButton()
    private lazy var checkButton = button("Verifica", #selector(check))
    private lazy var playButton = button("Gioca", #selector(play))
    private lazy var engineButton = button("Scegli…", #selector(chooseEngine))
    private lazy var gameButton = button("Scegli…", #selector(chooseGame))
    private let spinner = NSProgressIndicator()
    private var window: NSWindow!
    private var process: Process?

    func applicationDidFinishLaunching(_ notification: Notification) {
        enginePath.stringValue = settings.string(forKey: "engine") ?? suggestedEngine()
        if let game = settings.string(forKey: "game"), FileManager.default.fileExists(atPath: game) {
            gamePath.stringValue = game
        }
        controls.addItems(withTitles: ["Controller", "Mouse e tastiera"])
        controls.selectItem(at: settings.bool(forKey: "mouse") ? 1 : 0)
        controls.target = self
        controls.action = #selector(saveControls)
        controls.setAccessibilityLabel("Comandi")

        let title = NSTextField(labelWithString: "3r1 MetalBridge")
        title.font = .systemFont(ofSize: 32, weight: .semibold)
        let setup = NSTextField(labelWithString: "Speed · 896 × 504 → 1664 × 936 · Metal nativo")
        setup.font = .monospacedSystemFont(ofSize: 12, weight: .medium)
        setup.textColor = .secondaryLabelColor

        let controlRow = row([caption("Comandi"), controls, NSView()])
        let forms = column([
            pathRow("Motore VIctory", enginePath, engineButton),
            pathRow("Eseguibile del gioco", gamePath, gameButton),
            controlRow
        ], spacing: 15)
        let card = NSBox()
        card.boxType = .custom
        card.borderWidth = 0
        card.cornerRadius = 12
        card.fillColor = .controlBackgroundColor
        card.contentViewMargins = NSSize(width: 18, height: 17)
        card.contentView = forms

        spinner.style = .spinning
        spinner.controlSize = .small
        spinner.isDisplayedWhenStopped = false
        spinner.widthAnchor.constraint(equalToConstant: 16).isActive = true
        spinner.heightAnchor.constraint(equalToConstant: 16).isActive = true
        status.textColor = .secondaryLabelColor
        status.maximumNumberOfLines = 4
        status.lineBreakMode = .byTruncatingTail
        let statusRow = row([spinner, status])
        let logsButton = button("Apri log", #selector(openLogs))
        logsButton.bezelStyle = .inline
        playButton.keyEquivalent = "\r"
        playButton.bezelColor = .controlAccentColor
        let actions = row([logsButton, NSView(), checkButton, playButton])

        let content = column([column([title, setup], spacing: 6), card, statusRow, actions],
                             spacing: 23, padding: 28)
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 650, height: 365),
                          styleMask: [.titled, .closable, .miniaturizable],
                          backing: .buffered, defer: false)
        window.title = "3r1 MetalBridge"
        window.delegate = self
        window.contentView = content

        let mainMenu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Esci da 3r1 MetalBridge",
                        action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)
        NSApp.mainMenu = mainMenu
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        refresh()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        return windowShouldClose(window) ? .terminateNow : .terminateCancel
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard process != nil else { return true }
        let alert = NSAlert()
        alert.messageText = "Sessione in corso"
        alert.informativeText = "Attendi la verifica o chiudi il gioco prima di uscire dal launcher."
        alert.runModal()
        return false
    }

    private func suggestedEngine() -> String {
        let local = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/ZverDVD/engine").path
        return FileManager.default.fileExists(atPath: local + "/target/engine/engine.json") ? local : ""
    }

    private func button(_ title: String, _ action: Selector) -> NSButton {
        let result = NSButton(title: title, target: self, action: action)
        result.bezelStyle = .rounded
        return result
    }

    private func column(_ views: [NSView], spacing: CGFloat, padding: CGFloat = 0) -> NSStackView {
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = spacing
        stack.edgeInsets = NSEdgeInsets(top: padding, left: padding, bottom: padding, right: padding)
        for view in views {
            view.widthAnchor.constraint(equalTo: stack.widthAnchor,
                                        constant: -2 * padding).isActive = true
        }
        return stack
    }

    private func row(_ views: [NSView]) -> NSStackView {
        let stack = NSStackView(views: views)
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 10
        return stack
    }

    private func caption(_ title: String) -> NSTextField {
        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.widthAnchor.constraint(equalToConstant: 122).isActive = true
        return label
    }

    private func pathRow(_ title: String, _ field: NSTextField, _ picker: NSButton) -> NSStackView {
        field.lineBreakMode = .byTruncatingMiddle
        field.toolTip = field.stringValue
        field.setAccessibilityLabel(title)
        field.textColor = .secondaryLabelColor
        field.widthAnchor.constraint(equalToConstant: 330).isActive = true
        picker.setAccessibilityLabel("Scegli " + title.lowercased())
        return row([caption(title), field, picker])
    }

    private func refresh(_ message: String? = nil) {
        let busy = process != nil
        let configured = !enginePath.stringValue.isEmpty && !gamePath.stringValue.isEmpty
        checkButton.isEnabled = !busy && configured
        playButton.isEnabled = !busy && configured
        engineButton.isEnabled = !busy
        gameButton.isEnabled = !busy
        controls.isEnabled = !busy
        enginePath.placeholderString = "Seleziona la cartella del motore"
        gamePath.placeholderString = "Seleziona l’eseguibile .exe"
        enginePath.toolTip = enginePath.stringValue
        gamePath.toolTip = gamePath.stringValue
        status.stringValue = message ?? (configured ? "Pronto per la verifica." : "Seleziona il motore e l’eseguibile del gioco.")
        if busy { spinner.startAnimation(nil) } else { spinner.stopAnimation(nil) }
    }

    private func selectPath(directory: Bool, field: NSTextField, key: String) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = directory
        panel.canChooseFiles = !directory
        panel.allowsMultipleSelection = false
        panel.prompt = "Seleziona"
        if !field.stringValue.isEmpty {
            let previous = URL(fileURLWithPath: field.stringValue)
            panel.directoryURL = directory ? previous : previous.deletingLastPathComponent()
        }
        panel.beginSheetModal(for: window) { response in
            guard response == .OK, let url = panel.url else { return }
            field.stringValue = url.path
            self.settings.set(url.path, forKey: key)
            self.refresh()
        }
    }

    @objc private func chooseEngine() { selectPath(directory: true, field: enginePath, key: "engine") }
    @objc private func chooseGame() { selectPath(directory: false, field: gamePath, key: "game") }
    @objc private func saveControls() { settings.set(controls.indexOfSelectedItem == 1, forKey: "mouse") }
    @objc private func check() { run("check") }
    @objc private func play() { run("play") }

    @objc private func openLogs() {
        let folder = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/3r1 MetalBridge")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            NSWorkspace.shared.open(folder)
        } catch { refresh(error.localizedDescription) }
    }

    private func run(_ action: String) {
        guard process == nil else { return }
        guard let script = Bundle.main.url(forResource: "metalbridge", withExtension: "sh") else {
            refresh("Lo script di avvio manca dall’app.")
            return
        }
        let task = Process()
        let pipe = Pipe()
        task.executableURL = URL(fileURLWithPath: "/bin/bash")
        task.arguments = [script.path, action, enginePath.stringValue, gamePath.stringValue,
                          controls.indexOfSelectedItem == 0 ? "controller" : "mouse"]
        task.standardOutput = pipe
        task.standardError = pipe
        process = task
        do {
            try task.run()
        } catch {
            process = nil
            refresh(error.localizedDescription)
            return
        }
        refresh(action == "check" ? "Verifica del motore in corso…" : "Sessione in corso. Il primo avvio può richiedere alcuni minuti.")
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            task.waitUntilExit()
            let success = task.terminationStatus == 0
            let message = String(decoding: data.suffix(2048), as: UTF8.self)
                .split(whereSeparator: \.isNewline).last.map(String.init)
            DispatchQueue.main.async { [weak self] in
                self?.process = nil
                self?.refresh(success
                    ? (action == "check" ? "Configurazione verificata." : "Sessione terminata.")
                    : (message ?? "Operazione interrotta. Consulta i log."))
            }
        }
    }
}

let app = NSApplication.shared
let delegate = MetalBridge()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
