import SwiftUI

/// The landing page: a local feature hub instead of a remote repository feed.
/// Everything that used to occupy its own tab bar slot (market, sources,
/// installed patches) is reachable from here, keeping the bottom bar at five
/// fixed destinations.
struct FeatureHubView: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var taskCenter: MigrationTaskCenter
    @ObservedObject private var auth = KeyAuthManager.shared
    // Page-level single entrance: the whole card list fades/slides in once.
    // Per-row @State animations would replay when List recycles rows.
    @State private var entranceShown = false

    /// Advanced tools section (files, search, cleaner, backups, Wi-Fi, ad
    /// blocker, save backups, file replace, migration).
    private let mostrarFerramentasAvancadas = false

    /// Whole "Device personalisation" section, header included. The `if` has
    /// to wrap the `Section`, not its contents, otherwise the header stays on
    /// screen with no rows under it.
    private let mostrarPersonalizacaoDispositivo = false

    /// Acknowledgements row inside "About". The page, its attribution and
    /// NOTICE.md stay in the bundle either way.
    private let mostrarAgradecimentos = false

    let onSelectTab: (AppSection) -> Void
    let onOpenSettings: () -> Void
    let onOpenLogs: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent(language.text("home.version"), value: appVersion)
                        .listRowBackground(Color.clear)
                    LabeledContent(
                        language.text("home.backend"),
                        value: SandboxAccess.backend.displayName
                    )
                    .listRowBackground(Color.clear)
                    if SandboxAccess.needsWorseQuery {
                        LabeledContent(
                            language.text("home.app_group"),
                            value: appGroupText
                        )
                        .foregroundStyle(appGroupValueColor)
                        .listRowBackground(Color.clear)
                        .contextMenu {
                            if let appGroupID = SandboxAccess.appGroup {
                                Button(language.text("home.app_group.copy")) {
                                    UIPasteboard.general.string = appGroupID
                                }
                            }
                        }
                        if SandboxAccess.appGroup == nil {
                            Text(language.text("home.app_group_warning"))
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .listRowBackground(Color.clear)
                        }
                    }
                } header: {
                    Text(language.text("home.status"))
                }

                Section {
                    LabeledContent(
                        language.text("license.name"),
                        value: auth.licencaNome.isEmpty ? "-" : auth.licencaNome
                    )
                    .listRowBackground(Color.clear)
                    LabeledContent(
                        language.text("license.seller"),
                        value: auth.licencaVendedor
                    )
                    .listRowBackground(Color.clear)
                    LabeledContent(
                        language.text("license.expiry"),
                        value: auth.licencaExpiraEm.isEmpty ? "-" : String(auth.licencaExpiraEm.prefix(10))
                    )
                    .listRowBackground(Color.clear)
                    LabeledContent(
                        language.text("license.udid"),
                        value: auth.deviceUDID
                    )
                    .listRowBackground(Color.clear)
                    .contextMenu {
                        Button(language.text("common.copy")) {
                            UIPasteboard.general.string = auth.deviceUDID
                        }
                    }
                } header: {
                    Text(language.text("license.section"))
                }

                if mostrarPersonalizacaoDispositivo {
                    Section {
                        NavigationLink {
                            GestaltCardsView()
                        } label: {
                            card(
                                "home.card.gestalt",
                                detail: "home.card.gestalt_detail",
                                icon: "cpu.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            KeypadThemeView()
                        } label: {
                            card(
                                "home.card.keypad",
                                detail: "home.card.keypad_detail",
                                icon: "circle.grid.3x3.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            SupervisedModeView()
                        } label: {
                            card(
                                "home.card.supervised",
                                detail: "home.card.supervised_detail",
                                icon: "checkmark.shield"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            SystemSettingsView()
                        } label: {
                            card(
                                "home.card.systemsettings",
                                detail: "home.card.systemsettings_detail",
                                icon: "text.bubble"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            LaunchArtworkView()
                        } label: {
                            card(
                                "home.card.launchartwork",
                                detail: "home.card.launchartwork_detail",
                                icon: "photo.on.rectangle.angled"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            IconComposerView()
                        } label: {
                            card(
                                "home.card.iconcomposer",
                                detail: "home.card.iconcomposer_detail",
                                icon: "square.grid.2x2.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            LiquidGlassView()
                        } label: {
                            card(
                                "home.card.liquidglass",
                                detail: "home.card.liquidglass_detail",
                                icon: "drop.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            ThemesUIView()
                        } label: {
                            card(
                                "home.card.themesui",
                                detail: "home.card.themesui_detail",
                                icon: "paintbrush.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            GestaltMiscView()
                        } label: {
                            card(
                                "home.card.misc",
                                detail: "home.card.misc_detail",
                                icon: "slider.horizontal.3"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            WallpaperLabView()
                        } label: {
                            card(
                                "home.card.wallpaperlab",
                                detail: "home.card.wallpaperlab_detail",
                                icon: "sparkles.rectangle.stack.fill"
                            )
                        }
                        .listRowBackground(Color.clear)
                    } header: {
                        Text(language.text("home.section.personalization"))
                    }
                }

                Section {
                    NavigationLink {
                        InstalledPatchesView(
                            onOpenMarket: { onSelectTab(.market) },
                            onOpenSettings: onOpenSettings,
                            onOpenLogs: onOpenLogs
                        )
                    } label: {
                        card(
                            "home.card.patches",
                            detail: "home.card.patches_detail",
                            icon: "square.stack.3d.up.fill"
                        )
                    }
                    .listRowBackground(Color.clear)

                    if GlobalSettings.shared.mostrarAbaMercado {
                        NavigationLink {
                            RepositoryNewView(
                                onOpenSettings: onOpenSettings,
                                onOpenLogs: onOpenLogs
                            )
                        } label: {
                            card(
                                "home.card.market",
                                detail: "home.card.market_detail",
                                icon: "bag.fill"
                            )
                        }
                        .listRowBackground(Color.clear)
                    }

                    if GlobalSettings.shared.mostrarAbaFontes {
                        NavigationLink {
                            RepositorySourcesView(
                                onOpenSettings: onOpenSettings,
                                onOpenLogs: onOpenLogs
                            )
                        } label: {
                            card(
                                "home.card.sources",
                                detail: "home.card.sources_detail",
                                icon: "globe"
                            )
                        }
                        .listRowBackground(Color.clear)
                    }
                } header: {
                    Text(language.text("home.section.content"))
                }

                if mostrarFerramentasAvancadas {
                    Section {
                        Button {
                            onSelectTab(.files)
                        } label: {
                            card(
                                "home.card.files",
                                detail: "home.card.files_detail",
                                icon: "folder.fill"
                            )
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.clear)

                        Button {
                            onSelectTab(.search)
                        } label: {
                            card(
                                "home.card.search",
                                detail: "home.card.search_detail",
                                icon: "magnifyingglass"
                            )
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            NotificationSoundView()
                        } label: {
                            card(
                                "home.card.sounds",
                                detail: "home.card.sounds_detail",
                                icon: "bell.badge.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            BackupCenterView()
                        } label: {
                            card(
                                "home.card.backups",
                                detail: "home.card.backups_detail",
                                icon: "externaldrive.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            WiFiShareView()
                        } label: {
                            card(
                                "home.card.wifishare",
                                detail: "home.card.wifishare_detail",
                                icon: "wifi"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            AdCacheBlockerView()
                        } label: {
                            card(
                                "home.card.adlock",
                                detail: "home.card.adlock_detail",
                                icon: "megaphone.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            AppSaveBackupView()
                        } label: {
                            card(
                                "home.card.savebackups",
                                detail: "home.card.savebackups_detail",
                                icon: "arrow.down.doc.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            FileReplaceView()
                        } label: {
                            card(
                                "home.card.filereplace",
                                detail: "home.card.filereplace_detail",
                                icon: "arrow.triangle.2.circlepath"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            MigrationView()
                        } label: {
                            card(
                                "home.card.migration",
                                detail: "home.card.migration_detail",
                                icon: "arrow.left.arrow.right.square.fill"
                            )
                        }
                        .badge(taskCenter.pendingResumes.count)
                        .listRowBackground(Color.clear)
                    } header: {
                        Text(language.text("home.section.data"))
                    }
                }

                Section {
                    NavigationLink {
                        LogView()
                    } label: {
                        card(
                            "home.card.logs",
                            detail: "home.card.logs_detail",
                            icon: "apple.terminal.fill"
                        )
                    }
                    .listRowBackground(Color.clear)

                    if mostrarAgradecimentos {
                        NavigationLink {
                            AcknowledgementsView()
                        } label: {
                            card(
                                "home.card.ack",
                                detail: "home.card.ack_detail",
                                icon: "heart.text.square.fill"
                            )
                        }
                        .listRowBackground(Color.clear)
                    }

                    RespringButton()
                        .listRowBackground(Color.clear)

                    Button(action: onOpenSettings) {
                        card(
                            "home.card.settings",
                            detail: "home.card.settings_detail",
                            icon: "gear"
                        )
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.clear)
                } header: {
                    Text(language.text("home.section.about"))
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .navigationTitle(language.text("tab.features"))
            .navigationBarTitleDisplayMode(.inline)
            .opacity(entranceShown ? 1 : 0)
            .offset(y: entranceShown ? 0 : 10)
            .onAppear {
                guard !entranceShown, !reduceMotion else {
                    entranceShown = true
                    taskCenter.refreshPendingResumes()
                    return
                }
                withAnimation(.easeOut(duration: 0.3)) {
                    entranceShown = true
                }
                taskCenter.refreshPendingResumes()
            }
            .toolbar {
                AppUtilityToolbar(
                    language: language,
                    onOpenSettings: onOpenSettings,
                    onOpenLogs: onOpenLogs
                )
            }
        }
    }

    // MARK: - Card row

    /// One consistent feature row: tinted SF Symbol, title, one-line detail.
    /// The same shape is reused for NavigationLink labels and plain Buttons
    /// so the list reads as one system.
    private func card(_ titleKey: String, detail: String, icon: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(language.text(titleKey))
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                Text(language.text(detail))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        } icon: {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    private var appGroupText: String {
        SandboxAccess.appGroup ?? language.text("home.app_group_missing")
    }

    private var appGroupValueColor: Color {
        SandboxAccess.appGroup == nil ? .orange : .secondary
    }
}
