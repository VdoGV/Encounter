import Foundation
import Observation

public enum FavoriteKind: String, Codable, Sendable, CaseIterable {
    case live, video, episode, cloud
}

public struct FavoriteVideo: Codable, Hashable, Sendable {
    public var origin: URL
    public var sourceKey: String
    public var sourceName: String
    public var videoID: String
    public var videoName: String
    public var poster: URL?
    public var posterHeaders: [String: String]
    public var year: String?

    public init(origin: URL, sourceKey: String, sourceName: String, videoID: String, videoName: String, poster: URL?, posterHeaders: [String: String], year: String?) {
        self.origin = origin
        self.sourceKey = sourceKey
        self.sourceName = sourceName
        self.videoID = videoID
        self.videoName = videoName
        self.poster = poster.flatMap(PosterResource.storable)
        self.posterHeaders = posterHeaders
        self.year = year
    }

    public init(origin fallback: URL, site: Site, video: Video) {
        self.init(origin: site.origin(or: fallback), sourceKey: site.sourceKey, sourceName: site.name, videoID: video.id, videoName: video.name, poster: video.poster, posterHeaders: video.posterHeaders, year: video.year)
    }

    /// Enough for the detail page to refetch this title. Playback addresses are not stored.
    public func listingVideo() -> Video? {
        var json: [String: JSONValue] = ["vod_id": .string(videoID), "vod_name": .string(videoName)]
        if let year { json["vod_year"] = .string(year) }
        if let poster { json["vod_pic"] = .string(posterField(poster)) }
        return Video(json: json, origin: origin)
    }

    /// `Video` reads artwork headers from the TVBox suffix on `vod_pic`.
    private func posterField(_ poster: URL) -> String {
        let headers = posterHeaders.filter { name, value in
            name.range(of: "^[A-Za-z0-9-]+$", options: .regularExpression) != nil && !value.contains("\r") && !value.contains("\n")
        }
        guard !headers.isEmpty else { return poster.absoluteString }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(headers), let json = String(data: data, encoding: .utf8) else { return poster.absoluteString }
        return poster.absoluteString + "@Headers=" + json
    }
}

public struct FavoriteEpisode: Codable, Hashable, Sendable {
    public var video: FavoriteVideo
    public var episodeFlag: String
    public var episodeName: String
    public var episodeID: String

    public init(video: FavoriteVideo, episodeFlag: String, episodeName: String, episodeID: String) {
        self.video = video
        self.episodeFlag = episodeFlag
        self.episodeName = episodeName
        self.episodeID = episodeID
    }

    public func historyContext() -> PlaybackHistoryContext {
        var context = PlaybackHistoryContext(origin: video.origin, sourceKey: video.sourceKey, sourceName: video.sourceName, videoID: video.videoID, videoName: video.videoName, poster: video.poster, episodeID: episodeID, episodeName: episodeName, episodeFlag: episodeFlag)
        context.year = video.year
        context.posterHeaders = video.posterHeaders.isEmpty ? nil : video.posterHeaders
        return context
    }

    /// Continue Watching's position only when that entry is still this episode. A later episode of the same video starts at 0. A finished entry also starts at 0, matching `resumePosition`.
    public func resumePosition(in entries: [PlaybackHistoryEntry]) -> Double {
        guard let entry = entries.first(where: { item in
            item.context.origin == video.origin && item.context.sourceKey == video.sourceKey && item.context.videoID == video.videoID
                && item.context.episodeFlag == episodeFlag && item.context.episodeName == episodeName
        }) else { return 0 }
        return entry.resumePosition
    }
}

public struct FavoriteCloudFile: Codable, Hashable, Sendable {
    public var driveKey: String
    public var folderID: String
    public var folderName: String
    public var fileID: String
    public var fileName: String
    public var size: Int64

    public init(driveKey: String, folderID: String, folderName: String, fileID: String, fileName: String, size: Int64) {
        self.driveKey = driveKey
        self.folderID = folderID
        self.folderName = folderName
        self.fileID = fileID
        self.fileName = fileName
        self.size = size
    }
}


public enum FavoriteItem: Codable, Hashable, Sendable, Identifiable {
    case live(Channel)
    case video(FavoriteVideo)
    case episode(FavoriteEpisode)
    case cloud(FavoriteCloudFile)

    public var kind: FavoriteKind {
        switch self {
        case .live: .live
        case .video: .video
        case .episode: .episode
        case .cloud: .cloud
        }
    }

    public var key: String {
        switch self {
        case .live(let channel):
            if LiveCatalog.isRoomAddress(channel.url) { return "live|" + channel.url.absoluteString }
            return "live|" + channel.id
        case .video(let video):
            return "video|" + EpisodeSkipSettings.scope(origin: video.origin, source: video.sourceKey, video: video.videoID)
        case .episode(let episode):
            let videoKey = EpisodeSkipSettings.scope(origin: episode.video.origin, source: episode.video.sourceKey, video: episode.video.videoID)
            return "episode|" + videoKey + "|" + episode.episodeFlag + "|" + episode.episodeName
        case .cloud(let file):
            return "cloud|" + file.driveKey + "|" + file.fileID
        }
    }

    public var id: String { key }

    public func matches(_ other: FavoriteItem) -> Bool {
        switch (self, other) {
        case (.live(let saved), .live(let channel)):
            return saved.id == channel.id || (LiveCatalog.isRoomAddress(channel.url) && saved.url == channel.url)
        default:
            return key == other.key
        }
    }
}

struct FavoriteDocument: Codable {
    var version: Int
    var items: [FavoriteItem]
}

@MainActor @Observable public final class Favorites {
    public private(set) var items: [FavoriteItem] = [] { didSet { revision &+= 1 } }
    public private(set) var revision = 0
    public private(set) var persistenceError: String?
    private let defaults: UserDefaults
    private static let storageKey = "favorites"
    public internal(set) var pins: [String] = []
    static let pinsKey = "favoritePins"
    public internal(set) var folders: [FavoriteFolder] = []
    static let foldersKey = "favoriteFolders"
    @ObservationIgnored public var onPinsChange: (@MainActor () -> Void)?
    @ObservationIgnored public var onFoldersChange: (@MainActor () -> Void)?
    @ObservationIgnored public var onChange: (@MainActor () -> Void)?
    private let compresses: Bool

    #if os(tvOS)
    nonisolated public static let compressesByDefault = true
    #else
    nonisolated public static let compressesByDefault = false
    #endif

    public init(defaults: UserDefaults = .standard, compresses: Bool = Favorites.compressesByDefault) {
        self.defaults = defaults
        self.compresses = compresses
        pins = defaults.stringArray(forKey: Self.pinsKey) ?? []
        if let data = Storage.data(defaults, Self.foldersKey), let saved = try? JSONDecoder().decode([FavoriteFolder].self, from: data) {
            folders = saved
        }
        if let data = Storage.data(defaults, Self.storageKey) {
            if let document = try? JSONDecoder().decode(FavoriteDocument.self, from: data), document.version == 2 {
                items = document.items.filter { $0.kind != .music }
            } else if let channels = try? JSONDecoder().decode([Channel].self, from: data) {
                items = channels.map { .live($0) }
            }
        }
        if adoptVideoFavorites() { persist() }
    }

    private func notifyChange() { onChange?() }

    private func adoptVideoFavorites() -> Bool {
        let adopted = "videoFavorites.adopted.v1"
        guard !defaults.bool(forKey: adopted) else { return false }
        defaults.set(true, forKey: adopted)
        guard let data = defaults.data(forKey: "videoFavorites"),
              let shows = try? JSONDecoder().decode([VideoFavorite].self, from: data) else { return false }
        var added = false
        for show in shows.reversed() {
            let video = FavoriteVideo(origin: show.origin, sourceKey: show.sourceKey, sourceName: show.sourceName, videoID: show.videoID, videoName: show.name, poster: show.poster, posterHeaders: show.posterHeaders ?? [:], year: show.year)
            let item = FavoriteItem.video(video)
            guard !items.contains(where: { $0.matches(item) }) else { continue }
            items.insert(item, at: 0)
            added = true
        }
        return added
    }

    public func contains(_ item: FavoriteItem) -> Bool { items.contains { $0.matches(item) } }

    public func toggle(_ item: FavoriteItem) {
        var removedKey: String?
        if let index = items.firstIndex(where: { $0.matches(item) }) { removedKey = items.remove(at: index).key }
        else { items.insert(item, at: 0) }
        persist()
        notifyChange()
        if let removedKey { forgetShelves(removedKey) }
    }

    public func removeLive(sourceIDs: Set<String> = [], channelIDs: Set<String> = []) {
        guard !sourceIDs.isEmpty || !channelIDs.isEmpty else { return }
        let before = items.count
        items.removeAll { item in
            guard case .live(let channel) = item else { return false }
            if let sourceID = channel.sourceID { return sourceIDs.contains(sourceID) }
            return channelIDs.contains(channel.id)
        }
        guard items.count != before else { return }
        persist()
        notifyChange()
    }

    public var syncValues: [String: FavoriteItem] {
        Dictionary(items.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
    }

    public func adopt(_ synced: [CloudSyncItem<FavoriteItem>]) {
        let order = items.map(\.key)
        let rank = Dictionary(order.enumerated().map { ($0.element, $0.offset) }, uniquingKeysWith: min)
        items = synced.sorted { lhs, rhs in
            if lhs.stamp != rhs.stamp { return lhs.stamp > rhs.stamp }
            return (rank[lhs.id] ?? Int.max, lhs.id) < (rank[rhs.id] ?? Int.max, rhs.id)
        }.map(\.value)
        persist()
    }

    public func moveOrigin(from old: URL, to new: URL) {
        var changed = false
        func move(_ video: FavoriteVideo) -> FavoriteVideo {
            guard video.origin.absoluteString == old.absoluteString else { return video }
            changed = true
            var video = video
            video.origin = new
            return video
        }
        let next = items.map { item -> FavoriteItem in
            switch item {
            case .video(let video): return .video(move(video))
            case .episode(var episode): episode.video = move(episode.video); return .episode(episode)
            default: return item
            }
        }
        guard changed else { return }
        let moved = Dictionary(zip(items, next).compactMap { $0.key != $1.key ? ($0.key, $1.key) : nil }, uniquingKeysWith: { first, _ in first })
        var seen = Set<String>()
        items = next.filter { seen.insert($0.key).inserted }
        rekeyShelves(moved)
        persist()
        notifyChange()
    }

    public func restore(_ items: [FavoriteItem]) {
        var seen = Set<String>()
        self.items = items.filter { seen.insert($0.key).inserted }
        persist()
        notifyChange()
    }

    public func items(_ kind: FavoriteKind) -> [FavoriteItem] { items.filter { $0.kind == kind } }

    public var kinds: [FavoriteKind] {
        let present = Set(items.map(\.kind))
        return FavoriteKind.allCases.filter(present.contains)
    }

    public var liveChannels: [Channel] {
        items.compactMap { if case .live(let channel) = $0 { channel } else { nil } }
    }

    func savePins() { defaults.set(pins, forKey: Self.pinsKey) }

    func saveFolders() {
        if let data = try? JSONEncoder().encode(folders) { Storage.save(data, defaults, Self.foldersKey, compressed: compresses) }
    }

    private func persist() {
        do {
            Storage.save(try JSONEncoder().encode(FavoriteDocument(version: 2, items: items)), defaults, Self.storageKey, compressed: compresses)
            persistenceError = nil
        } catch {
            persistenceError = error.localizedDescription
        }
    }

    enum Storage {
        static let compressedLimit = 384 * 1024
        static func compressedKey(_ key: String) -> String { key + ".lzfse" }
        static func data(_ defaults: UserDefaults, _ key: String) -> Data? {
            if let packed = defaults.data(forKey: compressedKey(key)),
               let data = try? (packed as NSData).decompressed(using: .lzfse) as Data { return data }
            return defaults.data(forKey: key)
        }
        static func save(_ data: Data, _ defaults: UserDefaults, _ key: String, compressed: Bool) {
            guard compressed else { defaults.set(data, forKey: key); return }
            guard let packed = try? (data as NSData).compressed(using: .lzfse) as Data else { return }
            guard packed.count <= compressedLimit else { return }
            defaults.set(packed, forKey: compressedKey(key))
            defaults.removeObject(forKey: key)
        }
        static func remove(_ defaults: UserDefaults, _ key: String) {
            defaults.removeObject(forKey: key)
            defaults.removeObject(forKey: compressedKey(key))
        }
    }
}
