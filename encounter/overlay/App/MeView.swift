import SwiftUI
import TVCore

/// The phone's Me page: everything that used to sit in More's second half — playback history, favorites,
/// offline downloads, cloud files, music — gathered in one grid. Each tile opens its section inside this page,
/// so Back returns to Me rather than jumping to a tab that no longer exists.
struct MeView: View {
    @Environment(Store.self) private var store
    private var openSection = SectionOpener()

    private struct Entry: Identifiable {
        let section: AppSection
        let subtitle: String
        var id: String { section.rawValue }
    }

    private var entries: [Entry] {
        let list: [Entry] = [
            Entry(section: .history, subtitle: L10n.text("Pick up where you stopped")),
            Entry(section: .favorites, subtitle: L10n.text("Shows, channels and songs you kept")),
            Entry(section: .downloads, subtitle: L10n.text("Episodes and movies kept offline")),
            Entry(section: .files, subtitle: L10n.text("Quark, UC and AList drives")),
            Entry(section: .music, subtitle: L10n.text("Search, albums and playlists")),
            Entry(section: .live, subtitle: L10n.text("Channels from your playlists")),
        ]
        return list.filter { !store.hiddenSections.contains($0.section) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.text("Me"))
                        .font(.largeTitle.weight(.bold))
                    Text(L10n.text("Your history, favorites and files, all in one place."))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(entries) { entry in
                        tile(entry)
                    }
                }
            }
            .pageContainer()
        }
        .scrollIndicators(.hidden)
        .screenBackdrop()
        .tabTitle(L10n.text("Me"))
    }

    private func tile(_ entry: Entry) -> some View {
        Button {
            // Music is its own player now: its tile hands the app over to music mode.
            if entry.section == .music { UserDefaults.standard.set(true, forKey: "encounterMusicMode") }
            else { openSection(entry.section) }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                iconTile(entry.section)
                Text(entry.section.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(entry.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .contentPanel(cornerRadius: 18)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(MeTileStyle())
    }

    private func iconTile(_ section: AppSection) -> some View {
        Image(systemName: section.icon)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 38, height: 38)
            .background(section.glyphTint.gradient, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .accessibilityHidden(true)
    }
}

private struct MeTileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.snappy(duration: 0.16), value: configuration.isPressed)
    }
}
