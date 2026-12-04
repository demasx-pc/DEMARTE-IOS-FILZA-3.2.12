import SwiftUI

/// The landing page: a local feature hub instead of a remote repository feed.
/// Everything that used to occupy its own tab bar slot (market, sources,
/// installed patches) is reachable from here, keeping the bottom bar at five
/// fixed destinations.
struct FeatureHubView: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var taskCenter: MigrationTaskCenter
    @ObservedObject private var autoBackup = FullBackupAutoService.shared
    @AppStorage("home_show_advanced_tools") private var mostrarFerramentasAvancadas = false
    @AppStorage("home_show_device_customization") private var mostrarPersonalizacaoDispositivo = true
    @AppStorage("home_show_acknowledgements") private var mostrarAgradecimentos = true
    @State private var appIcon: UIImage? = UIApplication.shared.appIcon
    let onSelectTab: (Tab) -> Void
    let onOpenSettings: () -> Void
    let onOpenLogs: () -> Void

    private var hasRunningTask: Bool {
        if case .running = taskCenter.state { return true }
        return false
    }

    var body: some View {
        NavigationView {
            ZStack {
                AmbientBackgroundView()
                    .ignoresSafeArea()

                List {
                Section {
                    HStack(alignment: .center, spacing: 14) {
                        Group {
                            if let appIcon {
                                Image(uiImage: appIcon)
                                    .resizable()
                                    .scaledToFit()
                            } else {
                                Image(systemName: "app.dashed")
                                    .resizable()
                                    .scaledToFit()
                                    .padding(14)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 58, height: 58)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Color(.separator).opacity(0.35), lineWidth: 0.5)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("HIKARI")
                                .font(.headline)
                            Text(
                                language.textf(
                                    "home.version_format",
                                    appVersion
                                )
                            )
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(Color.clear)

                    if hasRunningTask {
                        Button {
                            onSelectTab(.tasks)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .foregroundStyle(.tint)
                                Text(language.text("home.running_tasks"))
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.clear)
                    }
                } header: {
                    Text(language.text("home.status"))
                }


                Section {
                        LabeledContent(
                            language.text("licence-verification research license.name"),
                            value: "Apache 2.0"
                        )
                        .listRowBackground(Color.clear)

                        LabeledContent(
                            language.text("home.app_group"),
                            value: appGroupText
                        )
                        .foregroundStyle(appGroupValueColor)
                        .listRowBackground(Color.clear)

                        if SandboxAccess.appGroup == nil {
                            Button {
                                onOpenSettings()
                            } label: {
                                Label(
                                    language.text("home.configure_pairing"),
                                    systemImage: "link.badge.plus"
                                )
                            }
                            .listRowBackground(Color.clear)
                        }
                } header: {
                    Text(language.text("home.status"))
                }

                if mostrarPersonalizacaoDispositivo {
                    Section {
                        NavigationLink {
                            GestaltCardsView()
                        } label: {
                            card(
                                "home.card.device_info",
                                detail: "home.card.device_info_detail",
                                icon: "cpu"
                            )
                        }
                        .listRowBackground(Color.clear)
                    } header: {
                        Text(language.text("home.section.device_customization"))
                    }
                }

                Section {
                    NavigationLink {
                        PatchProjectsView()
                    } label: {
                        card(
                            "home.card.patches",
                            detail: "home.card.patches_detail",
                            icon: "shippingbox.fill"
                        )
                    }
                    .listRowBackground(Color.clear)

                    NavigationLink {
                        CleanerView()
                    } label: {
                        card(
                            "home.card.cleaner",
                            detail: "home.card.cleaner_detail",
                            icon: "trash.slash.fill"
                        )
                    }
                    .listRowBackground(Color.clear)

                    NavigationLink {
                        AdCacheBlockerView()
                    } label: {
                        card(
                            "home.card.ad_cache_blocker",
                            detail: "home.card.ad_cache_blocker_detail",
                            icon: "shield.lefthalf.filled.badge.checkmark"
                        )
                    }
                    .listRowBackground(Color.clear)

                    NavigationLink {
                        BackupTabView()
                    } label: {
                        card(
                            "home.card.backups",
                            detail: "home.card.backups_detail",
                            icon: "clock.arrow.trianglehead.counterclockwise.rotate.90"
                        )
                    }
                    .listRowBackground(Color.clear)

                } header: {
                    Text(language.text("home.section.device_features"))
                }

                if mostrarFerramentasAvancadas {
                    Section {
                        NavigationLink {
                            BackupCenterView()
                        } label: {
                            card(
                                "home.card.backup_center",
                                detail: "home.card.backup_center_detail",
                                icon: "externaldrive.fill.badge.timemachine"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            MigrationView()
                        } label: {
                            card(
                                "home.card.migration",
                                detail: "home.card.migration_detail",
                                icon: "arrow.left.arrow.right.circle.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            AppSaveBackupView()
                        } label: {
                            card(
                                "home.card.app_save",
                                detail: "home.card.app_save_detail",
                                icon: "arrow.down.doc.fill"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            WallpaperLabView()
                        } label: {
                            card(
                                "home.card.wallpaper_lab",
                                detail: "home.card.wallpaper_lab_detail",
                                icon: "photo.on.rectangle.angled"
                            )
                        }
                        .listRowBackground(Color.clear)

                        NavigationLink {
                            FileReplaceView()
                        } label: {
                            card(
                                "home.card.replace",
                                detail: "home.card.replace_detail",
                                icon: "doc.on.doc.fill"
                            )
                        }
                        .listRowBackground(Color.clear)
                    } header: {
                        Text(language.text("home.section.advanced_tools"))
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
        }
        .navigationTitle("HIKARI")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    if hasRunningTask {
                        Button {
                            onSelectTab(.tasks)
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.tint)
                        }
                        .accessibilityLabel(language.text("tabs.tasks"))
                    }

                    Button(action: onOpenLogs) {
                        Image(systemName: "apple.terminal")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityLabel(language.text("home.card.logs"))

                    Button(action: onOpenSettings) {
                        Image(systemName: "gear")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityLabel(language.text("tabs.settings"))
                }
            }
        }
        .refreshable {
            autoBackup.refresh()
        }
        .onAppear {
            autoBackup.refresh()
        }
    }
    }

    private func card(
        _ titleKey: String,
        detail: String,
        icon: String
    ) -> some View {
        HStack(spacing: 12) {
            AppRowIcon(systemName: icon)

            VStack(alignment: .leading, spacing: 2) {
                Text(language.text(titleKey))
                    .foregroundStyle(.primary)
                Text(language.text(detail))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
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
