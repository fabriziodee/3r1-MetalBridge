import Foundation

struct LocalizedMessage {
    let key: String
    let arguments: [String]

    init(_ key: String, _ arguments: String...) {
        self.key = key
        self.arguments = arguments
    }

    func text(_ language: String) -> String {
        LanguageCatalog.text(key, language: language, arguments: arguments)
    }
}

enum LanguageCatalog {
    static let system = "system"
    static let preferenceKey = "launcher-language"

    static let supported: [String] = Bundle.main.localizations
        .filter { $0 != "Base" }
        .sorted { nativeName($0).localizedStandardCompare(nativeName($1)) == .orderedAscending }

    static let initialPreference: String = {
        let saved = UserDefaults.standard.string(forKey: preferenceKey) ?? system
        return supported.contains(saved) ? saved : system
    }()

    static func resolve(_ selection: String, preferred: [String] = Locale.preferredLanguages,
                        available: [String] = supported) -> String {
        if selection != system, available.contains(selection) { return selection }
        // Prefer an exact regional translation, then one for the same language.
        for preference in preferred {
            let code = normalized(preference)
            if let exact = available.first(where: { normalized($0) == code }) { return exact }
            guard let language = code.split(separator: "-").first else { continue }
            if let root = available.first(where: { normalized($0) == String(language) }) { return root }
            if let regional = available.first(where: { normalized($0).split(separator: "-").first == language }) {
                return regional
            }
        }
        return "en"
    }

    static func nativeName(_ language: String) -> String {
        let locale = Locale(identifier: language)
        return locale.localizedString(forIdentifier: language)?.capitalized(with: locale) ?? language
    }

    static func text(_ key: String, language: String, arguments: [String] = []) -> String {
        let template = localized(key, in: language) ?? localized(key, in: "en") ?? key
        guard !arguments.isEmpty else { return template }
        return String(format: template, locale: Locale(identifier: language), arguments: arguments)
    }

    private static let catalogs: [String: Bundle] = {
        Dictionary(uniqueKeysWithValues: supported.compactMap { language in
            guard let resources = Bundle.main.resourceURL,
                  let bundle = Bundle(url: resources.appendingPathComponent("\(language).lproj", isDirectory: true)) else { return nil }
            return (language, bundle)
        })
    }()

    private static func localized(_ key: String, in language: String) -> String? {
        let missing = "\u{1F}"
        guard let value = catalogs[language]?.localizedString(forKey: key, value: missing, table: nil),
              value != missing else { return nil }
        return value
    }

    private static func normalized(_ code: String) -> String {
        code.replacingOccurrences(of: "_", with: "-").lowercased()
    }
}
