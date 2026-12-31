#!/bin/bash
set -euo pipefail

src=$(cd -- "$(dirname -- "$0")" && pwd -P)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/metalbridge-localization.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
app="$tmp/CatalogTests.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
cp -R "$src"/Resources/*.lproj "$app/Resources/"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleExecutable</key><string>CatalogTests</string>
<key>CFBundleIdentifier</key><string>io.github.fabriziodee.metalbridge.catalogtests</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST
cat > "$tmp/CatalogTests.swift" <<'SWIFT'
import Foundation

@main
struct CatalogTests {
    static func main() throws {
        let locales = LanguageCatalog.supported
        precondition(Set(locales).isSuperset(of: ["en", "it", "es", "fr", "de", "pt-BR"]))
        precondition(LanguageCatalog.resolve("system", preferred: ["es-MX"]) == "es")
        precondition(LanguageCatalog.resolve("system", preferred: ["pt_PT"]) == "pt-BR")
        precondition(LanguageCatalog.resolve("system", preferred: ["ja-JP", "fr-CA"]) == "fr")
        precondition(LanguageCatalog.resolve("system", preferred: ["ja-JP"]) == "en")
        precondition(LanguageCatalog.resolve("it", preferred: ["en-GB"]) == "it")
        precondition(LanguageCatalog.text("button.play", language: "it") == "Gioca")
        precondition(LanguageCatalog.text("button.play", language: "en") == "Play")
        precondition(LanguageCatalog.text("button.play", language: "ja") == "Play")
        precondition(LocalizedMessage("shaders.quiet", "0:01:30").text("de").contains("0:01:30"))
        precondition(LocalizedMessage("error.runtimeMissing", "x86_64").text("fr").contains("x86_64"))

        let ticks = (0...40).map { "pace32 tick frame=\($0) ns=\(1_000_000_000 + $0 * 50_000_000)" }
        let shown = (0...120).map {
            "pace32 display frame=\($0 / 3) fg=\($0 % 3) shown_ns=\(1_000_000_000 + $0 * 16_666_666)"
        }
        let telemetry = ViceMacTelemetry.sample((ticks + shown).joined(separator: "\n"))
        precondition(telemetry?.frameGeneration == 3)
        precondition(abs((telemetry?.renderedFPS ?? 0) - 20) < 0.1)
        precondition(abs((telemetry?.displayedFPS ?? 0) - 60) < 0.1)
        precondition(telemetry?.renderedP95Milliseconds == 50)
        precondition(ViceMacTelemetry.sample(shown[0]) == nil)
        precondition(EngineSwitches.accepts("WINMAC_RENDER_SCALE", viceMac: true))
        precondition(EngineSwitches.accepts("RAYS", viceMac: true))
        precondition(!EngineSwitches.accepts("PATH", viceMac: true))
        precondition(!EngineSwitches.accepts("WINMAC_OUTPUT\n", viceMac: true))
        precondition(EngineSwitches.accepts("VICTORY_OUTPUT", viceMac: false))
        precondition(!EngineSwitches.accepts("ZV_TRANSLATE_SKIP", viceMac: false))
        let workspace = try EngineSwitches.workspace()
        defer { try? FileManager.default.removeItem(at: workspace) }
        let file = try EngineSwitches.write(["WINMAC_TEST": "with spaces=a=b"], to: workspace, viceMac: true)
        let serialized = try String(contentsOf: file, encoding: .utf8)
        precondition(serialized == "WINMAC_TEST=with spaces=a=b\n")

        func catalog(_ language: String) throws -> [String: String] {
            let resource = Bundle.main.resourceURL!.appendingPathComponent("\(language).lproj/Localizable.strings")
            let data = try Data(contentsOf: resource)
            let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
            return plist as! [String: String]
        }
        let english = try catalog("en")
        for locale in locales {
            let values = try catalog(locale)
            precondition(Set(values.keys) == Set(english.keys), "Incomplete catalog: \(locale)")
            for (key, value) in values {
                let pattern = "%(?:[0-9]+\\$)?@|%%"
                let format = try NSRegularExpression(pattern: pattern)
                func matches(_ text: String) -> [String] {
                    format.matches(in: text, range: NSRange(text.startIndex..., in: text))
                        .compactMap { Range($0.range, in: text).map { String(text[$0]) } }
                }
                precondition(!value.isEmpty && matches(value) == matches(english[key]!),
                             "Invalid format in \(locale): \(key)")
                precondition(LanguageCatalog.text(key, language: locale) == value, "Unloaded translation: \(locale) \(key)")
            }
        }
        print("Language selection, fallback and \(english.count) strings passed for \(locales.count) catalogs.")
    }
}
SWIFT
CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-"$tmp/module-cache"}" swiftc -parse-as-library \
    "$src/Localization.swift" "$src/ViceMacTelemetry.swift" "$src/EngineSwitches.swift" \
    "$tmp/CatalogTests.swift" -o "$app/MacOS/CatalogTests"
"$app/MacOS/CatalogTests"
