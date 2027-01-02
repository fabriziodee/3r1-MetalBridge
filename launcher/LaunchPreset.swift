import Foundation

struct LaunchPreset: Codable, Identifiable {
    let version: Int
    var id: UUID
    let name: String
    let base: Preset
    var viceMac: ViceMacOptions?
    var peripherals: PeripheralOptions?
    let victory: Victory?
    var parameters: [String: String]

    struct Victory: Codable {
        let input: String
        let console: String
        let hdr: String
        let framegen: String
        let dualsense: String
        let variant: String
        let output: String
        let render: String
        let prewarm: Bool
        let jobs: String

        init(_ settings: Settings) {
            input = settings.input
            console = settings.console
            hdr = settings.hdr
            framegen = settings.framegen
            dualsense = settings.dualsense
            variant = settings.variant
            output = settings.output
            render = settings.render
            prewarm = settings.prewarm
            jobs = settings.jobs
        }

        func apply(to settings: inout Settings) {
            settings.input = input
            settings.console = console
            settings.hdr = hdr
            settings.framegen = framegen
            settings.dualsense = dualsense
            settings.variant = variant
            settings.output = output
            settings.render = render
            settings.prewarm = prewarm
            settings.jobs = jobs
        }
    }

    init(name: String, settings: Settings) {
        version = 1
        id = UUID()
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        base = settings.activePreset
        viceMac = settings.usesViceMac ? settings.viceMac : nil
        peripherals = settings.usesViceMac ? settings.peripherals : nil
        victory = settings.usesViceMac ? nil : Victory(settings)
        parameters = settings.engineOverrides
    }

    var isNamed: Bool {
        !name.isEmpty && name.count <= 80 && name.rangeOfCharacter(from: .controlCharacters) == nil
    }

    func apply(to settings: inout Settings) {
        guard base.isViceMac == settings.usesViceMac else { return }
        settings.selectPreset(base)
        if let viceMac, var peripherals {
            // A portable profile leaves the recipient's local controls file selected.
            if peripherals.controls.isEmpty { peripherals.controls = settings.peripherals.controls }
            settings.viceMac = viceMac
            settings.peripherals = peripherals
        }
        victory?.apply(to: &settings)
        settings.engineOverrides = parameters
    }

    var portable: LaunchPreset {
        var copy = self
        copy.peripherals?.controls = ""
        copy.parameters = parameters.filter { Self.portableParameter($0.key, value: $0.value) }
        return copy
    }

    static func read(data: Data) throws -> LaunchPreset {
        guard data.count <= 65_536 else { throw CocoaError(.fileReadTooLarge) }
        let preset = try JSONDecoder().decode(Self.self, from: data)
        guard preset.version == 1, preset.isNamed, preset.hasValidOptions else {
            throw CocoaError(.fileReadCorruptFile)
        }
        var copy = preset.portable
        copy.id = UUID()
        return copy
    }

    private var hasValidOptions: Bool {
        let radio = ["auto", "on", "off"]
        if base.isViceMac {
            guard let opts = viceMac, let peripherals, victory == nil, opts.preset == base else { return false }
            return ["", "1280x720", "1664x936", "1920x1080", "2560x1440", "3200x1800", "3840x2160"].contains(opts.output)
                && ["", "44", "45", "50", "52", "58", "66"].contains(opts.scale)
                && ["auto", "metalfx", "fsr4"].contains(opts.upscaler)
                && ["auto", "off", "2", "3", "4"].contains(opts.framegen)
                && ["", "0", "2", "4", "8", "16"].contains(opts.aniso)
                && ["", "0", "1", "2", "3"].contains(opts.mips)
                && ["preset", "output"].contains(opts.drawable)
                && ["", "pc", "xbox", "playstation"].contains(opts.keymap)
                && [opts.crowd, opts.traffic, opts.draw].allSatisfy {
                    ["", "0.20", "0.30", "0.40", "0.50", "0.60", "0.75", "1.00"].contains($0)
                }
                && ["auto", "1", "2", "3", "4"].contains(peripherals.xinputSlot)
                && [peripherals.pads, peripherals.keys, peripherals.mouse, peripherals.dualSense,
                    peripherals.rumble, peripherals.audio].allSatisfy { radio.contains($0) }
        }
        guard let opts = victory, viceMac == nil, peripherals == nil else { return false }
        return ["controller", "mouse"].contains(opts.input) && ["series-s", "series-x"].contains(opts.console)
            && radio.contains(opts.hdr) && radio.contains(opts.dualsense)
            && ["auto", "off", "on", "2", "3", "4"].contains(opts.framegen)
            && ["standard", "stable", "diagnostics"].contains(opts.variant)
            && ["1280x720", "1664x936", "1920x1080", "2560x1440", "3840x2160"].contains(opts.output)
            && ["0.5", "0.58", "0.666667", "0.75", "1"].contains(opts.render)
            && (opts.jobs.isEmpty || (1...8).map(String.init).contains(opts.jobs))
    }

    private static let shareableParameters: Set<String> = [
        "RAYS", "RAYS_PLUS", "WINEMSYNC", "WINESYNC",
        "WINMAC_CONSOLE", "WINMAC_OUTPUT", "WINMAC_PRESENT_MAX", "WINMAC_RENDER_SIZE",
        "WINMAC_RENDER_SCALE", "WINMAC_METAL_DRAWABLE", "WINMAC_UPSCALER", "WINMAC_UPSCALER_MODE",
        "WINMAC_HDR", "WINMAC_FSR4", "WINMAC_FSR4_MODE", "WINMAC_FRAME_RATE", "WINMAC_SET",
        "WINMAC_GRAPHICS_PRESET", "WINMAC_CROWD_DENSITY", "WINMAC_TRAFFIC_DENSITY", "WINMAC_DRAW_SCALE",
        "WINMAC_METAL_ANISOTROPY", "WINMAC_METAL_TEX_MIP_DROP", "WINMAC_METAL_TILE_KINDS",
        "WINMAC_METALFX_FG", "WINMAC_METALFX_FG_FACTOR", "WINMAC_METALFX_FG_CLEAN",
        "WINMAC_METALFX_TEMPORAL_CLAMP", "WINMAC_METAL_VIEW_USAGE", "WINMAC_METAL_GOVERNOR",
        "WINMAC_METAL_GEOMETRY_REPLACE_BLEND", "WINMAC_SHADOW_ATLAS_BOUNDS",
        "WINMAC_METAL_MERGE_MESH_DRAWS", "WINMAC_METAL_MERGE_INDIRECT_MESH_DRAWS",
        "WINMAC_ONE_TIME_DRAWS", "WINMAC_WIRE_OVERLAY",
        "WINMAC_AMBIENT", "WINMAC_AMBIENT_SHADE", "WINMAC_AMBIENT_SKY", "WINMAC_AMBIENT_FLOOR",
        "WINMAC_AMBIENT_REFLECT_FLOOR", "WINMAC_AUDIO_CUSHION_MS", "WINMAC_PAD_RUMBLE",
        "WINMAC_KEYMAP", "WINMAC_AIM_TOGGLE", "WINMAC_METAL_FPS_OVERLAY"
    ]

    private static func portableParameter(_ key: String, value: String) -> Bool {
        shareableParameters.contains(key)
            && value.range(of: #"^[A-Za-z0-9_.,%+\-=]{0,80}$"#, options: .regularExpression) != nil
    }
}
