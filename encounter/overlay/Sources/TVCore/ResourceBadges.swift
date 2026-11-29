import Foundation

/// A Xperience-style Badge Pack: groups of rules that match a resource's file name and draw a small badge over it.
/// The JSON is imported from a public URL and cached locally, so it works again without the network.
public struct BadgePack: Codable, Sendable {
    public var groups: [BadgeGroup] = []
    public var filters: [BadgeFilter] = []

    public init() {}
}

public struct BadgeGroup: Codable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var color: String?
    public var borderColor: String?
    public var isExpanded: Bool?

    public init(id: String, name: String, color: String? = nil, borderColor: String? = nil, isExpanded: Bool? = nil) {
        self.id = id; self.name = name; self.color = color; self.borderColor = borderColor; self.isExpanded = isExpanded
    }
}

/// One rule. `pattern` is an ICU regular expression (Xperience packs use inline flags such as `(?i)`); when it
/// matches the resource name, the badge is shown using `imageURL` (a webp the app decodes with ImageIO).
public struct BadgeFilter: Codable, Sendable, Identifiable {
    public var type: String?
    public var id: String
    public var name: String
    public var pattern: String
    public var tagColor: String?
    public var borderColor: String?
    public var textColor: String?
    public var tagStyle: String?
    public var imageURL: String?
    public var isEnabled: Bool?
    public var groupId: String?

    public init(id: String, name: String, pattern: String, type: String? = nil, tagColor: String? = nil,
                borderColor: String? = nil, textColor: String? = nil, tagStyle: String? = nil,
                imageURL: String? = nil, isEnabled: Bool? = nil, groupId: String? = nil) {
        self.id = id; self.name = name; self.pattern = pattern; self.type = type; self.tagColor = tagColor
        self.borderColor = borderColor; self.textColor = textColor; self.tagStyle = tagStyle
        self.imageURL = imageURL; self.isEnabled = isEnabled; self.groupId = groupId
    }

    /// The parsed regex, or nil when the pattern is invalid. Compiling is cached by pattern: the player redraws
    /// several times a second, so recompiling every rule on every redraw is what made matching slow.
    public var regex: NSRegularExpression? {
        Self.compiled[pattern]
    }

    /// Compiled patterns, shared across rules and packs. A missing key means "not compiled yet"; NSNull means an
    /// invalid pattern (so we don't retry it each time). Guarded by a lock because matching may run off the main actor.
    nonisolated(unsafe) private static let compiled: PatternCache = PatternCache()
    private final class PatternCache: @unchecked Sendable {
        private let lock = NSLock()
        private var storage: [String: NSRegularExpression?] = [:]
        subscript(pattern: String) -> NSRegularExpression? {
            lock.lock(); defer { lock.unlock() }
            if let hit = storage[pattern] { return hit }
            let made = try? NSRegularExpression(pattern: pattern)
            storage[pattern] = made
            return made
        }
    }
}

/// The result of matching one rule against a resource name, with the order it appeared in its pack.
public struct BadgeMatch: Sendable, Identifiable {
    public var filter: BadgeFilter
    public var packIndex: Int
    public var order: Int
    public var groupOrder: Int
    public var id: String { "\(packIndex)-\(order)-\(filter.id)" }
}

public enum ResourceBadgeMatcher {
    /// Matches the enabled rules of `packs` against `name`, keeping the packs' and groups' order.
    public static func matches(name: String, in packs: [BadgePack]) -> [BadgeMatch] {
        guard !name.isEmpty else { return [] }
        var result: [BadgeMatch] = []
        let range = NSRange(name.startIndex..., in: name)
        for (packIndex, pack) in packs.enumerated() {
            let groupOrder = Dictionary(uniqueKeysWithValues: pack.groups.enumerated().map { ($0.element.id, $0.offset) })
            let ordered = pack.filters.enumerated().sorted { a, b in
                let ga = groupOrder[a.element.groupId ?? ""] ?? Int.max
                let gb = groupOrder[b.element.groupId ?? ""] ?? Int.max
                if ga != gb { return ga < gb }
                return a.offset < b.offset
            }
            for (order, filter) in ordered {
                guard filter.isEnabled != false, let regex = filter.regex else { continue }
                if regex.firstMatch(in: name, range: range) != nil {
                    result.append(BadgeMatch(filter: filter, packIndex: packIndex, order: order,
                                             groupOrder: groupOrder[filter.groupId ?? ""] ?? Int.max))
                }
            }
        }
        return result
    }
}

/// A stored import: its address, the fetched pack, and when it was last fetched (shown as the cache state).
public struct BadgePackEntry: Codable, Sendable, Identifiable {
    public var address: String
    public var pack: BadgePack
    public var fetchedAt: Date
    public var id: String { address }

    public init(address: String, pack: BadgePack, fetchedAt: Date = Date()) {
        self.address = address; self.pack = pack; self.fetchedAt = fetchedAt
    }
}
