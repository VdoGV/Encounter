import SwiftUI
import TVCore
import UniformTypeIdentifiers

/// Settings › Resource Card Badge. Import a Badge Pack from a pasted URL or a local JSON file; rules matching the
/// video's own parameters (4K, SDR, H264 …) are drawn over the player's info row. Everything is local once imported.
struct BadgeSettingsView: View {
    @State private var store = ResourceBadgeStore.shared
    @State private var address = ""

    /// Representative video parameters for the preview: each draws a built-in badge, and imported pack
    /// rules override the ones they match. Capped at eight, the way the reference player demonstrates packs.
    private static let samples = ["HW", "SDR", "H264", "4K", "简中", "MP4", "24FPS", "25Mbps"]

    var body: some View {
        SettingsPage(title: L10n.text("Resource Card Badge"), symbol: "rosette") {
            SettingsGroup(footer: L10n.text("Import a Badge Pack by URL or from a local JSON file. Badges matching the video's parameters show above the player's seek bar.")) {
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
                Button {
                    // Opened from the window root, not from this pushed settings page: a fileImporter inside a
                    // nested sheet presents a picker that can be seen but not tapped.
                    RootFileImport.shared.present(.badgePack)
                } label: {
                    Label(L10n.text("Import Badge Pack from File"), systemImage: "square.and.arrow.down")
                }
                .buttonStyle(.bordered)
                .disabled(store.importing)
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

            SettingsGroup(title: L10n.text("Preview"),
                          footer: L10n.text("Every video parameter gets a built-in badge. An imported Badge Pack replaces the matching ones with its own artwork.")) {
                // The built-in gallery always draws each sample, so the preview is never empty. Pack rules
                // that match a parameter override that parameter's built-in badge with the pack's image.
                HStack(spacing: 8) {
                    ForEach(store.presentations(for: Self.samples)) { item in
                        if let match = item.match {
                            ResourceBadgeImage(filter: match.filter).frame(height: 26)
                        } else {
                            BuiltinBadgeView(tag: item.tag, height: 26)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}
