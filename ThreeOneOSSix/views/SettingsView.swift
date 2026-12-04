import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var language
    @EnvironmentObject private var appState: AppState
    @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.english.rawValue
    // Mirrors SoundEffects.isEnabled so the effect player reads one source of
    // truth (UserDefaults) while the toggle gets @AppStorage semantics.
    @AppStorage("sound.effects.enabled") private var soundEffectsEnabled = true
    // Gates high-risk experimental flows (Siri AI experimental mode) behind
    // an explicit opt-in; the flows stay hidden until this is on.
    @AppStorage(FeatureVisibility.developerModeStorageKey) private var experimentalFeaturesEnabled = false

    /// Row that opens a web page instead of running the in-app version check.
    /// Replace the URL here to point somewhere else — nothing else has to
    /// change.
    private let demarteLink = URL(string: "https://zyo.se/demarte")!

    /// Bottom "GitHub" row: destination and the right-hand caption. Both are
    /// plain strings, so renaming the row is a one-line edit here.
    private let githubLink = URL(string: "https://zyo.se/demarte")!
    private let githubDisplayName = "DEMARTE STORE"

    /// Acknowledgements & licence row. Hidden from the UI only; the page and
    /// its attribution stay in the bundle.
    private let mostrarAgradecimentos = false

    /// Whole "Interaction sounds" section (sound-effect toggle plus the
    /// App Store icon fallback toggle). Hidden from the UI only; both
    /// services keep running with their stored values.
    private let mostrarSonsDeInteracao = false

    /// "Experimental features" section: the opt-in toggle plus its footer.
    /// Hiding it does not disable the flows — the stored value still gates
    /// them exactly as before.
    private let mostrarRecursosExperimentais = false

    /// "Reset Collections" row inside the Wallpapers section. Hidden from the
    /// UI only; the destination view and its service stay in the bundle.
    private let mostrarRedefinirCollections = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        AppLogo()

                        VStack(alignment: .leading, spacing: 3) {
                            Text("DEMARTE STORE #10K").font(.headline)
                            Text(language.text("common.version", appVersion))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section(language.text("settings.language")) {
                    // Inline, not segmented: with four languages the segmented
                    // control truncates "Tiếng Việt" to "Tiếng…" on a narrow
                    // device. Inline renders one row per language under the
                    // section header, which is also the platform idiom for a
                    // list this long.
                    Picker(language.text("settings.language"), selection: $languageCode) {
                        ForEach(AppLanguage.selectableLanguages) { option in
                            Text(option.displayName).tag(option.rawValue)
                        }
                    }
                    .pickerStyle(.inline)
                    .onAppear {
                        if languageCode != AppLanguage.brazilianPortuguese.rawValue {
                            languageCode = AppLanguage.brazilianPortuguese.rawValue
                        }
                    }
                }

                Section {
                    NavigationLink {
                        BackupCenterView()
                    } label: {
                        Label(
                            language.text("backup.title"),
                            systemImage: "externaldrive.badge.timemachine"
                        )
                    }

                    if mostrarAgradecimentos {
                        NavigationLink {
                            AcknowledgementsView()
                        } label: {
                            Label(
                                language.text("ack.title"),
                                systemImage: "heart.text.square.fill"
                            )
                        }
                    }

                    RespringButton()
                } header: {
                    Text(language.text("settings.backup"))
                }

                if mostrarSonsDeInteracao {
                    Section {
                        Toggle(isOn: $soundEffectsEnabled) {
                            Label(
                                language.text("settings.sound_effects"),
                                systemImage: "speaker.wave.2"
                            )
                        }
                        // W5d: store-artwork fallback for icon-less migration
                        // rows; off keeps the app fully offline.
                        Toggle(isOn: Binding(
                            get: { StoreIconFallbackService.isEnabled },
                            set: { StoreIconFallbackService.setEnabled($0) }
                        )) {
                            Label(
                                language.text("settings.storeicon_fallback"),
                                systemImage: "network"
                            )
                        }
                    } header: {
                        Text(language.text("settings.sound_effects"))
                    } footer: {
                        Text(language.text("settings.sound_effects_footer"))
                    }
                }

                Section {
                    Link(destination: demarteLink) {
                        HStack {
                            Label(
                                language.text("settings.check_update"),
                                systemImage: "arrow.triangle.down.circle"
                            )
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                } header: {
                    Text(language.text("settings.update_header"))
                } footer: {
                    Text(language.text("settings.update_footer"))
                }

                if mostrarRecursosExperimentais {
                    Section {
                        Toggle(isOn: $experimentalFeaturesEnabled) {
                            Label(
                                language.text("settings.experimental"),
                                systemImage: "flask"
                            )
                        }
                    } header: {
                        Text(language.text("settings.experimental_header"))
                    } footer: {
                        Text(language.text("settings.experimental_footer"))
                    }
                }

                if mostrarRedefinirCollections,
                   WallpaperFeatureSupportPolicy.isSupported(
                       major: AppInfo.versionTuple.major
                   ) {
                    Section {
                        NavigationLink {
                            WallpaperResetSettingsView()
                        } label: {
                            Label(
                                language.text("wallpaper.reset"),
                                systemImage: "arrow.counterclockwise"
                            )
                        }
                    } header: {
                        Text(language.text("tab.wallpapers"))
                    } footer: {
                        Text(language.text("wallpaper.reset_settings_footer"))
                    }
                }

                Section(language.text("common.device")) {
                    LabeledContent(language.text("dashboard.hardware_model"), value: AppInfo.displayMachineName)
                    LabeledContent(language.text("settings.ios_version"), value: "\(AppInfo.osVersion) (\(AppInfo.osBuild))")
                    LabeledContent(language.text("settings.access_backend"), value: SandboxAccess.backend.displayName)
                    LabeledContent(language.text("settings.app_group"), value: appGroupStatus)
                    NavigationLink {
                        SandboxDiagnosticsView()
                    } label: {
                        Label(language.text("sandbox.diag.title"), systemImage: "stethoscope")
                    }
                }

                Section {
                    HStack {
                        Text(language.text("settings.current_version"))
                        Spacer()
                        Text(language.text(appState.isSupported ? "settings.supported" : "settings.unsupported"))
                        .foregroundStyle(appState.isSupported ? Color.green : Color.red)
                    }
                    LabeledContent("iOS 17", value: ExploitSupportPolicy.verifiedIOS17Range)
                    LabeledContent("iOS 18", value: ExploitSupportPolicy.verifiedIOS18Range)
                    LabeledContent(
                        "iOS 26",
                        value: "\(ExploitSupportPolicy.verifiedIOS26BadQueryRange) · \(ExploitSupportPolicy.verifiedIOS26WorseQueryRange)"
                    )
                    LabeledContent("iOS 27", value: ExploitSupportPolicy.verifiedIOS27Range)
                    // 27.3 is a separate row on purpose: its boundary is a
                    // build number, not a version number, and folding it into
                    // the row above would read as "all of 27.3 is supported".
                    LabeledContent(
                        "iOS 27.3",
                        value: "\(ExploitSupportPolicy.verifiedIOS27BuildGatedRange) · \(ExploitSupportPolicy.verifiedIOS27Builds.joined(separator: ", "))"
                    )
                    if let reason = appState.unsupportedMessage {
                        // The reason was computed at launch but never rendered
                        // anywhere, so an unsupported device only ever saw a
                        // red badge with no explanation. Show it here for every
                        // unsupported case, not just iOS 18.
                        Text(reason)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } header: {
                    Text(language.text("settings.verified_versions"))
                } footer: {
                    Text(language.text("settings.supported_versions_footer"))
                }

                Section(language.text("settings.github")) {
                    Link(destination: githubLink) {
                        HStack(spacing: 12) {
                            Label("DemasX IOS", systemImage: "link")
                            Spacer()
                            Text(githubDisplayName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                }
            }
            .tint(AppTheme.accent)
            .scrollContentBackground(.hidden)
            .navigationTitle(language.text("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(language.text("common.done")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            ?? "1.0"
    }

    private var appGroupStatus: String {
        guard SandboxAccess.needsWorseQuery else { return "—" }
        return SandboxAccess.appGroup ?? language.text("settings.app_group_missing")
    }
}
