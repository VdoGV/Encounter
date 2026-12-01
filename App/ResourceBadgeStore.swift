import SwiftUI
import TVCore

/// The imported Badge Packs: their source files, the parsed rules and when each was imported. A singleton so the
/// Settings page that manages them and the player that renders them see the same state without environment wiring.
@MainActor @Observable final class ResourceBadgeStore {
    static let shared = ResourceBadgeStore()

    private(set) var entries: [BadgePackEntry] = []
    /// The last import's message, shown in the Settings page.
    var message: String?
    private(set) var importing = false

    /// Bumped whenever the packs change, so cached matches go stale without comparing whole packs.
    /// Read externally to redraw the player when packs change; `Int` is `Equatable`, unlike `BadgePackEntry`.
    private(set) var revision = 0
    /// name (file name or title) + revision -> matches. Matching compiles and sorts every rule, so caching it keeps
    /// the player from redoing that work on each of its frequent redraws.
    private var matchCache: [String: [BadgeMatch]] = [:]
    /// tags -> presentations. Each parameter resolves to an imported pack's artwork (an override) or nil
    /// (draw the built-in badge). Cached so the player's frequent redraws don't recompile rules per tag.
    private var presentCache: [String: [BadgePresentation]] = [:]

    private static let file = "resource-badge-packs.json"
    private static var root: URL {
        #if os(tvOS)
        URL.cachesDirectory.appending(path: "com.tvbox.yingxia/Badges", directoryHint: .isDirectory)
        #else
        URL.applicationSupportDirectory.appending(path: "com.tvbox.yingxia/Badges", directoryHint: .isDirectory)
        #endif
    }

    private init() {
        if let saved = Self.load() { entries = saved }
    }

    private static func load() -> [BadgePackEntry]? {
        try? JSONDecoder().decode([BadgePackEntry].self, from: Data(contentsOf: root.appendingPathComponent(file)))
    }
    private func save() {
        try? FileManager.default.createDirectory(at: Self.root, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: Self.root.appendingPathComponent(Self.file), options: .atomic)
        }
    }

    /// The packs used for matching, in the order shown in Settings.
    var packs: [BadgePack] { entries.map(\.pack) }
    var isEmpty: Bool { entries.isEmpty }

    /// Imports a Badge Pack JSON address: fetch it, validate, then cache it. A duplicate address is refreshed in
    /// place. Kept alongside the file importer so both a pasted URL and a local file work.
    func importPack(address raw: String) async {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { message = L10n.text("Enter a Badge JSON URL"); return }
        guard let url = URL(string: text), let scheme = url.scheme, ["http", "https"].contains(scheme.lowercased()) else {
            message = L10n.text("Enter a valid http(s) URL"); return
        }
        importing = true
        defer { importing = false }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                message = L10n.text("Couldn't import the Badge Pack (HTTP %d)", http.statusCode); return
            }
            await importData(data, name: text)
        } catch {
            message = L10n.text("Couldn't import the Badge Pack: %@", error.localizedDescription)
        }
    }

    /// Imports a Badge Pack JSON file the user picked: read its data, validate, then cache it. Re-importing the same
    /// file (by name) refreshes it in place. All the work is local — no address or network is involved.
    func importPack(fileURL: URL) async {
        let scoped = fileURL.startAccessingSecurityScopedResource()
        defer { if scoped { fileURL.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: fileURL) else {
            message = L10n.text("Couldn't read the Badge Pack file"); return
        }
        await importData(data, name: fileURL.lastPathComponent)
    }

    /// Parses downloaded file data into a pack and stores it. Shared so a URL and a local file behave identically.
    private func importData(_ data: Data, name: String) async {
        importing = true
        defer { importing = false }
        do {
            var pack = try JSONDecoder().decode(BadgePack.self, from: data)
            // A pack with no rules can never draw anything: treat it as a bad file.
            guard !pack.filters.isEmpty else { message = L10n.text("No badge rules found in this JSON"); return }
            // Older files may omit `isEnabled`; an absent value means enabled, which the matcher already assumes.
            pack.filters = pack.filters.map {
                var filter = $0
                if filter.isEnabled == nil { filter.isEnabled = true }
                if filter.imageURL == nil { filter.imageURL = "" }
                return filter
            }
            let entry = BadgePackEntry(address: name, pack: pack)
            if let index = entries.firstIndex(where: { $0.address == name }) {
                entries[index] = entry
            } else {
                entries.append(entry)
            }
            invalidate()
            save()
            message = L10n.text("Imported %d badge rules", pack.filters.count)
        } catch {
            message = L10n.text("Couldn't import the Badge Pack: %@", error.localizedDescription)
        }
    }

    func remove(_ entry: BadgePackEntry) {
        entries.removeAll { $0.id == entry.id }
        invalidate()
        save()
    }

    private func invalidate() {
        revision += 1
        matchCache.removeAll()
        presentCache.removeAll()
    }

    /// The badges matching a resource name, for the player and the Settings preview. Results are cached by name and
    /// invalidated when the packs change, so the player's frequent redraws don't recompile every rule each time.
    func matches(for name: String) -> [BadgeMatch] {
        let key = "\(revision)|\(name)"
        if let cached = matchCache[key] { return cached }
        let found = ResourceBadgeMatcher.matches(name: name, in: packs)
        matchCache[key] = found
        return found
    }

    /// Resolves each video parameter to the badge it should draw: the first imported pack rule that matches
    /// that single parameter overrides the built-in artwork; parameters with no rule keep their built-in badge.
    /// Matching per parameter (instead of one joined string) is what lets independent parameters each show one.
    func presentations(for tags: [String]) -> [BadgePresentation] {
        guard !tags.isEmpty else { return [] }
        let key = "\(revision)|\(tags.joined(separator: "\u{1}"))"
        if let cached = presentCache[key] { return cached }
        let resolved = tags.map { tag -> BadgePresentation in
            BadgePresentation(tag: tag, match: matches(for: tag).first)
        }
        presentCache[key] = resolved
        return resolved
    }

    /// One representative badge per group of the imported packs, capped at `limit`. This mirrors the
    /// reference player's preview, which shows what kinds of artwork a subscription provides rather than
    /// matching any one video. Prefers enabled rules that carry artwork, keeps pack/group order stable.
    func previewBadges(limit: Int = 8) -> [BadgeFilter] {
        var seenGroups = Set<String>()
        var seenImages = Set<String>()
        var result: [BadgeFilter] = []
        for pack in packs {
            let groups: [String?] = pack.groups.isEmpty ? [nil] : pack.groups.map { $0.id }
            for groupID in groups {
                guard let groupID else { continue }
                if seenGroups.contains(groupID) { continue }
                let candidates = pack.filters.filter { filter in
                    filter.groupId == groupID && filter.isEnabled != false &&
                    !(filter.imageURL ?? "").isEmpty
                }
                guard let pick = candidates.first(where: { !seenImages.contains($0.imageURL ?? "") })
                        ?? candidates.first else { continue }
                seenGroups.insert(groupID)
                seenImages.insert(pick.imageURL ?? "")
                result.append(pick)
                if result.count >= limit { return result }
            }
        }
        return result
    }
}
