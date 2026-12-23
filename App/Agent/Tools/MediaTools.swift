import SwiftUI
import TVCore

/// Live TV, music, novels and manga. A section the app hides (the App Store build's Music before a subscription,
/// Manga and Novels without source lists) has no tools: they are left out of the list and refuse if called.
@MainActor enum MediaTools {
    static func make(_ context: AgentToolContext) -> [AppTool] {
        var tools: [AppTool] = []
        if context.isAvailable(.live) { tools += live(context) }
        if context.isAvailable(.music) { tools += music(context) }
        return tools
    }

    // MARK: Live TV

    static func liveID(_ source: LiveSource) -> String { "l_" + AgentToolKit.digest(source.id).prefix(10) }

    private static func live(_ context: AgentToolContext) -> [AppTool] {
        let store = context.store
        func source(_ id: String) throws -> LiveSource {
            try context.require(.live)
            guard let source = store.liveSources.first(where: { liveID($0) == id }) else {
                throw AgentToolError("No live playlist has the id `\(id)`. Call live_list without a playlist.")
            }
            return source
        }
        func channels(_ source: LiveSource) async throws -> [Channel] {
            let key = liveID(source)
            if let cached = context.playlists[key], Date().timeIntervalSince(cached.at) < 600 { return cached.channels }
            let playlist = try await AgentToolKit.withTimeout(30, "The playlist") { try await HTTPClient().playlist(source) }
            context.playlists[key] = (playlist.channels, playlist.guide, Date())
            return playlist.channels
        }
        return [
            AppTool("live_list", .read, """
                Without playlist_id: the viewer's live TV playlists. With one: its channels (name, group), \
                optionally only those matching query or in group, with a channel number for live_play.
                """, Schema.object([
                    "playlist_id": Schema.string("A playlist id from live_list."),
                    "query": Schema.string("Only channels whose name contains this text."),
                    "group": Schema.string("Only channels in this group."),
                ])) { args in
                    try context.require(.live)
                    guard let id = try args.string("playlist_id") else {
                        let items = store.liveSources.map { JSONValue.obj(["playlist_id": .str(liveID($0)), "name": .str($0.name)]) }
                        return .capped("playlists", items, limit: 30)
                    }
                    let all = try await channels(try source(id))
                    let query = try args.string("query"), group = try args.string("group")
                    let matching = all.enumerated().filter { _, channel in
                        (query.map { channel.name.localizedCaseInsensitiveContains($0) } ?? true) && (group.map { channel.group == $0 } ?? true)
                    }
                    var groups: [String] = []
                    for channel in all where !groups.contains(channel.group) { groups.append(channel.group) }
                    let result = JSONValue.capped("channels", matching.map { index, channel in
                        .obj(["channel": .num(index + 1), "name": .str(channel.name), "group": .text(channel.group)])
                    }, limit: 30, extra: ["total": .num(all.count), "groups": .list(groups.prefix(30).map { .str($0) })])
                    // A search's channels are cards to tap; a whole playlist isn't.
                    guard query != nil || group != nil else { return result }
                    return AgentCard.attach(matching.prefix(30).map { index, channel in
                        AgentCard(id: "\(id)/\(index + 1)", title: channel.name, subtitle: channel.group.isEmpty ? nil : channel.group,
                                  poster: channel.logo, play: ["playlist_id": .str(id), "channel": .num(index + 1)],
                                  action: "live_play", symbol: "tv", square: true)
                    }, to: result)
                },

            AppTool("live_play", .read, """
                Plays a live channel of a playlist, by its number from live_list or its name.
                """, Schema.object([
                    "playlist_id": Schema.string("A playlist id from live_list."),
                    "channel": Schema.numberOrText("The channel's number from live_list, or its name."),
                ], required: ["playlist_id", "channel"])) { args in
                    let source = try source(try args.requiredString("playlist_id"))
                    let all = try await channels(source)
                    let value = args.values["channel"] ?? .null
                    let channel: Channel?
                    if case .number(let number) = value { channel = all.indices.contains(Int(number) - 1) ? all[Int(number) - 1] : nil }
                    else if let name = value.string {
                        channel = all.first { $0.name == name } ?? Int(name).flatMap { all.indices.contains($0 - 1) ? all[$0 - 1] : nil }
                            ?? all.first { $0.name.localizedCaseInsensitiveContains(name) }
                    } else { channel = nil }
                    guard let channel else { throw AgentToolError("No such channel in this playlist.") }
                    let addresses = LiveGuide.addresses(for: source, playlist: context.playlists[liveID(source)]?.guide, in: store)
                    let guide = LiveGuide(addresses: addresses, context: GuideRequestContext(sourceID: source.id, origin: source.url, headers: source.headers))
                    guide?.load(all)
                    store.watch(channel, in: LiveLineup(title: source.name, channels: all), guide: guide)
                    return .obj(["playing": .str(channel.name), "playlist": .str(source.name)])
                },
        ]
    }

}
