import SwiftUI
import TVCore
import UniformTypeIdentifiers

/// Settings › Resource Card Badge. Import a Badge Pack from a pasted URL or a local JSON file; rules matching the
/// video's own parameters (4K, SDR, H264 …) are drawn over the player's info row. Everything is local once imported.
struct BadgeSettingsView: View {
    @State private var store = ResourceBadgeStore.shared
    @State private var address = ""
    @State private var showsImporter = false

    /// The video-parameter text used by the preview, exercising several common rules at once.
    private static let sample = "HW SDR H264 4K HLS"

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
                    showsImporter = true
                } label: {
                    Label(L10n.text("Import Badge Pack from File"), systemImage: "square.and.arrow.down")
                }
                .buttonStyle(.bordered)
                .disabled(store.importing)
                .fileImporter(isPresented: $showsImporter, allowedContentTypes: [.json]) { result in
                    switch result {
                    case .success(let url):
                        Task { await store.importPack(fileURL: url) }
                    case .failure(let error):
                        store.message = L10n.text("Couldn't read the Badge Pack file: %@", error.localizedDescription)
                    }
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
                             : L10n.text("No badges match these video parameters"))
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
