import SwiftUI

/// The landing page: a local feature hub instead of a remote repository feed.
/// Everything that used to occupy its own tab bar slot (market, sources,
/// installed patches) is reachable from here, keeping the bottom bar at five
/// fixed destinations.
struct FeatureHubView: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var taskCenter: MigrationTaskCenter

    let onSelectTab: (AppSection) -> Void
    let onOpenSettings: () -> Void
    let onOpenLogs: () -> Void

    private var hasPendingMigration: Bool {
        !taskCenter.pendingResumes.isEmpty || taskCenter.isRunning
    }

    var body: some View {
        List {
            if hasPendingMigration {
                Section {
                    Button {
                        onSelectTab(.home)
                    } label: {
                        HStack(spacing: 12) {
                            AppRowIcon(systemName: "arrow.triangle.2.circlepath.circle.fill")
                            VStack(alignment: .leading, spacing: 2) {
                                Text(language.text("home.migration_pending_title"))
                                    .foregroundStyle(.primary)
                                Text(language.text("home.migration_pending_detail"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            if taskCenter.isRunning {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .buttonStyle(.plain)
                } header: {
                    Text(language.text("home.status"))
                }
            }

            Section {
                HStack {
                    Text(language.text("home.app_group"))
                    Spacer(minLength: 0)
                    Text(appGroupText)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .appFont(.body)

                if let lproj = SandboxAccess.lprojName,
                   let bundle = SandboxAccess.localeBundle {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(language.text("home.locale_bundle"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(lproj)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                        Text(bundle.path)
                            .font(.caption2.monospaced())
                            .foregroundStyle(.tertiary)
                            .lineLimit(2)
                            .truncationMode(.middle)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text(language.text("home.section.about"))
            }

            Section {
                NavigationLink {
                    PatchProjectsView(
                        onOpenSettings: onOpenSettings,
                        onOpenLogs: onOpenLogs
                    )
                } label: {
                    card(
                        "home.card.new",
                        detail: "home.card.new_detail",
                        icon: "plus.square.fill.on.square.fill"
                    )
                }

                NavigationLink {
                    RepositoryMarketplaceView()
                } label: {
                    card(
                        "home.card.market",
                        detail: "home.card.market_detail",
                        icon: "storefront.fill"
                    )
                }

                NavigationLink {
                    RepositorySourcesView()
                } label: {
                    card(
                        "home.card.sources",
                        detail: "home.card.sources_detail",
                        icon: "books.vertical.fill"
                    )
                }

                NavigationLink {
                    AppDataBrowserView()
                } label: {
                    card(
                        "home.card.app_data",
                        detail: "home.card.app_data_detail",
                        icon: "externaldrive.fill.badge.person.crop"
                    )
                }

                NavigationLink {
                    AdCacheBlockerView()
                } label: {
                    card(
                        "home.card.adlock",
                        detail: "home.card.adlock_detail",
                        icon: "shield.lefthalf.filled.badge.checkmark"
                    )
                }

                NavigationLink {
                    BackupCenterView()
                } label: {
                    card(
                        "home.card.full_backup",
                        detail: "home.card.full_backup_detail",
                        icon: "arrow.clockwise.circle.fill"
                    )
                }

                NavigationLink {
                    WallpaperLabView(
                        onOpenSettings: onOpenSettings,
                        onOpenLogs: onOpenLogs
                    )
                } label: {
                    card(
                        "home.card.wallpapers",
                        detail: "home.card.wallpapers_detail",
                        icon: "photo.on.rectangle.angled"
                    )
                }
            } header: {
                Text(language.text("home.section.device"))
            }

            Section {
                NavigationLink {
                    GestaltRegionView()
                } label: {
                    card(
                        "home.card.gestalt_region",
                        detail: "home.card.gestalt_region_detail",
                        icon: "globe.badge.chevron.backward"
                    )
                }

                NavigationLink {
                    GestaltCardsView()
                } label: {
                    card(
                        "home.card.gestalt",
                        detail: "home.card.gestalt_detail",
                        icon: "slider.horizontal.3"
                    )
                }

                NavigationLink {
                    SupervisedModeView()
                } label: {
                    card(
                        "home.card.supervised",
                        detail: "home.card.supervised_detail",
                        icon: "checkmark.shield.fill"
                    )
                }

                NavigationLink {
                    LimitedCleanerView()
                } label: {
                    card(
                        "home.card.cleaner",
                        detail: "home.card.cleaner_detail",
                        icon: "sparkles"
                    )
                }

                NavigationLink {
                    LogView()
                } label: {
                    card(
                        "home.card.logs",
                        detail: "home.card.logs_detail",
                        icon: "doc.plaintext.fill"
                    )
                }

                NavigationLink {
                    MigrationView()
                } label: {
                    card(
                        "home.card.migration",
                        detail: "home.card.migration_detail",
                        icon: "arrow.left.arrow.right.square.fill"
                    )
                }
            } header: {
                Text(language.text("home.section.tools"))
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.clear)
        .navigationTitle(language.text("tab.home"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    onOpenSettings()
                } label: {
                    Image(systemName: "gearshape.fill")
                }
                .accessibilityLabel(Text(language.text("tab.settings")))
            }
        }
    }

    private func card(_ titleKey: String, detail: String, icon: String) -> some View {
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

    private var appVersionText: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    private var appGroupText: String {
        SandboxAccess.appGroup ?? language.text("home.app_group_missing")
    }
}
