import Foundation

/// Maps the system's ordered language preference list onto the languages this
/// app actually ships. Kept free of SwiftUI/UIKit so it can be unit-tested
/// without a running app.
///
/// Return values are raw strings rather than `AppLanguage` cases on purpose:
/// `AppLanguage` lives in a file that imports SwiftUI, so referencing it here
/// would make this file unlinkable in the standalone `swiftc` test harness.
/// Callers do `AppLanguage(rawValue:)` once at the boundary.
enum LanguageResolver {
    static let simplifiedChinese = "zh-Hans"
    static let korean = "ko"
    static let vietnamese = "vi"
    static let brazilianPortuguese = "pt-BR"
    static let english = "en"

    /// First-run language for this build. The device locale is no longer
    /// consulted: 3106 ships Portuguese as the default UI language, and the
    /// user can still pick English in Settings.
    static let defaultLanguage = brazilianPortuguese

    /// Bumped when the shipped default changes. Installs seeded by an older
    /// default are moved to `defaultLanguage` exactly once, then the stored
    /// value is authoritative again.
    static let defaultMigrationVersion = 1

    /// Closest shipped language for an ordered preference list
    /// (`Locale.preferredLanguages`). English is the documented fallback.
    ///
    /// Kept for tests and for any future "follow the system" mode; the launch
    /// path no longer calls it, because the default is now fixed.
    ///
    /// Iteration order is the caller's order, not the order of the checks
    /// below: `preferredLanguages` puts the user's current system language
    /// first and fallbacks after, so an explicit user preference must beat our
    /// own default ranking. `["en-US", "ko-KR"]` therefore resolves to `en`,
    /// and `["ko-KR", "en-US"]` to `ko`.
    ///
    /// Chinese variants all collapse to Simplified: 3106 ships no Traditional
    /// bundle, so a zh-Hant reader gets more from Simplified than from a
    /// language they cannot read. Portuguese collapses to pt-BR for the same
    /// reason: there is no pt-PT bundle, and either regional bundle reads
    /// better than English.
    static func resolve(preferred: [String]) -> String {
        for raw in preferred {
            // Region-qualified tags ("zh-Hant-TW") and bare ones ("ko") both
            // reach the same prefix check. Case is normalized because BCP-47
            // tags are case-insensitive and iOS has historically emitted
            // "zh-cn" as well as "zh-CN".
            let language = raw.lowercased()

            if language.hasPrefix("zh") { return simplifiedChinese }
            if language.hasPrefix("ko") { return korean }
            if language.hasPrefix("vi") { return vietnamese }
            if language.hasPrefix("pt") { return brazilianPortuguese }
            if language.hasPrefix("en") { return english }
        }
        return english
    }

    /// Seeds the stored UI language. Called from `ThreeOneOSSixApp.init()` so
    /// the very first body already renders in the right language.
    ///
    /// Precedence:
    /// 1. No stored value  → `defaultLanguage` (pt-BR).
    /// 2. Stored value, migration not yet applied → `defaultLanguage` once.
    /// 3. Stored value, migration applied → untouched. A choice made in
    ///    Settings always wins from then on.
    ///
    /// The migration exists because earlier builds seeded from the device
    /// locale and therefore stored `en` on English devices. Removing the
    /// `applied < migrationVersion` branch keeps those installs on English and
    /// only affects fresh installs.
    static func seedIfNeeded(defaults: UserDefaults = .standard,
                             storageKey: String = "appLanguage",
                             migrationKey: String = "appLanguage.defaultMigration",
                             migrationVersion: Int = LanguageResolver.defaultMigrationVersion) {
        let stored = defaults.string(forKey: storageKey)
        let applied = defaults.integer(forKey: migrationKey)

        if stored == nil || applied < migrationVersion {
            defaults.set(defaultLanguage, forKey: storageKey)
        }
        defaults.set(migrationVersion, forKey: migrationKey)
    }
}
