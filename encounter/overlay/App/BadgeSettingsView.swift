import SwiftUI
import TVCore

/// Settings › Resource Card Badge. Import Xperience Badge Pack JSON addresses; rules matching a resource's file
/// name are drawn over the player's info row. Everything is local once imported.
struct BadgeSettingsView: View {
    @State private var store = ResourceBadgeStore.shared
    @State private var address = ""
    @Environment(\.openURL) private var openURL

    /// The file name used by the preview, exercising several common rules at once.
    private static let sample = "Example.Movie.2026.2160p.WEB-DL.REMUX.DV.HDR10Plus.Atmos.TrueHD.7.1.NFLX.HMAX.x265"
    private static let site = "https://xperience-app.com/"

    var body: some View {
        SettingsPage(title: L10n.text("Resource Card Badge"), symbol: "rosette") {
            SettingsGroup(footer: L10n.text("After importing a Badge Pack, badges matched in a resource's file name show at the bottom of the player's info row. Multiple public JSON addresses are supported.")) {
                HStack(spacing: 8) {
                    TextField(L10n.text("Paste Badge JSON URL"), text: $address)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .keyboardType(.URL)
                        #endif
                    Button {
                        let value = address
                        Task { await store.importPack(address: value); if store.message != nil { address = "" } }
                    } label: {
                        if store.importing { ProgressView() }
                        else { Label(L10n.text("Import"), systemImage: "plus") }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(store.importing || address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                if let siteURL = URL(string: Self.site) {
                    Button { openURL(siteURL) } label: {
                        Label(L10n.text("Open the Xperience badge website"), systemImage: "safari")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.tint)
                }
                if let message = store.message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
            }

            if !store.entries.isEmpty {
                SettingsGroup(title: L10n.text("Imported Badge Packs")) {
                    ForEach(store.entries) { entry in
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.pack.groups.first?.name ?? L10n.text("Badge Pack"))
                                    .font(.body)
                                Text(L10n.text("%lld rules · cached", entry.pack.filters.count))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            Button(role: .destructive) { store.remove(entry) } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
            }

            SettingsGroup(title: L10n.text("Preview")) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(Self.sample)
                        .font(.body)
                        .textSelection(.enabled)
                    let matches = store.matches(for: Self.sample)
                    if matches.isEmpty {
                        Text(store.isEmpty ? L10n.text("Import a Badge Pack to see the preview")
                             : L10n.text("No badges match this file name"))
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        ResourceBadgeRow(matches: matches, height: 26)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}
