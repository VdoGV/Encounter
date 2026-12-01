import SwiftUI
import TVCore
import UniformTypeIdentifiers

/// Settings › Resource Card Badge. Import a Badge Pack from a pasted URL or a local JSON file; rules matching the
/// video's own parameters (4K, SDR, H264 …) are drawn over the player's info row. Everything is local once imported.
struct BadgeSettingsView: View {
    @State private var store = ResourceBadgeStore.shared
    @State private var address = ""

    /// Representative video parameters used when no pack is imported, so the preview is never empty.
    private static let samples = ["4K", "HDR10", "H264", "SDR", "简中", "MP4", "Dolby Digital Plus", "7.1"]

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
                          footer: L10n.text("A preview of the active subscriptions. One badge per group, up to eight.")) {
                // With imported packs, mirror the reference player: one representative badge per group.
                // Without any pack, fall back to the built-in gallery so the preview is never empty.
                let packBadges = store.previewBadges(limit: 8)
                HStack(spacing: 10) {
                    if !packBadges.isEmpty {
                        ForEach(packBadges, id: \.id) { filter in
                            ResourceBadgeImage(filter: filter).frame(height: 30)
                        }
                    } else {
                        ForEach(Self.samples, id: \.self) { tag in
                            BuiltinBadgeView(tag: tag, height: 30)
                        }
                    }
                }
                .padding(.horizontal, 10).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
                // Pack artwork is designed for dark video frames; a dark plate makes it legible here.
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.82)))
                .padding(.vertical, 4)
            }
        }
    }
}
