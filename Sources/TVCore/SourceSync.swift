import Foundation

/// iCloud sync of the sources people collect by hand besides video subscriptions (#3023, #3014, #2065, #2270): music
/// sources and extensions, comic sources and repositories, book source lists and their switches, live plugins. Each kind
/// is one `CloudSync` ledger, keyed so that the same source added on two devices is one item: its address when it came
/// from one, else its script's checksum. A device that adopts a source with an address fetches the script from there
/// when it first needs it, as Apple TV already does after clearing its caches; a script imported from a file travels in
/// the ledger while it fits its kind's share of iCloud's 1 MB. Sign-ins, cookies and source settings stay on each device.
public enum SourceSync {
    /// Compressed script bytes each kind may carry. Favorites, history, subscriptions and imported files (160 KB) share
    /// the rest of the 1 MB.
    nonisolated static let musicScriptBudget = 96 * 1024
    nonisolated static let extensionScriptBudget = 48 * 1024
    nonisolated static let mangaScriptBudget = 48 * 1024

    /// The address, when a device can fetch the script from it again.
    static func fetchable(_ url: URL?) -> URL? {
        guard let url, let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return nil }
        return url
    }

    /// A script source's name in the ledger: its address, else its script's checksum, else (its file gone) its local id.
    static func key(origin: URL?, checksum: String?, id: String) -> String {
        if let origin = fetchable(origin) { return "url:" + origin.absoluteString }
        if let checksum { return "sha:" + checksum }
        return "id:" + id
    }

    /// The local id for a source another device added: the one its key carries, else a new one.
    static func localID(for key: String) -> String { key.hasPrefix("id:") ? String(key.dropFirst(3)) : UUID().uuidString }
    static func checksum(in key: String) -> String? { key.hasPrefix("sha:") ? String(key.dropFirst(4)) : nil }

    /// Items in list order: by place, then key, so additions two devices made at one place keep one order everywhere.
    static func ordered<Value>(_ items: [CloudSyncItem<Value>], rank: (Value) -> Int) -> [CloudSyncItem<Value>] {
        items.sorted { (rank($0.value), $0.id) < (rank($1.value), $1.id) }
    }

    struct ScriptFile: Sendable {
        let checksum: String
        /// Nil when the file isn't text or is far past every budget.
        let text: String?
        let compressed: Int
    }

    /// Script files as sync reads them, read again only when they change: every flush asks, and hashing and compressing
    /// a large script each time would cost the main thread for nothing.
    @MainActor private static var scriptFiles: [String: (stamp: String, file: ScriptFile?)] = [:]

    @MainActor static func scriptFile(_ url: URL) -> ScriptFile? {
        guard let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey]), let size = values.fileSize else { return nil }
        let stamp = "\(size)|\(values.contentModificationDate?.timeIntervalSince1970 ?? 0)"
        if let cached = scriptFiles[url.path], cached.stamp == stamp { return cached.file }
        var file: ScriptFile?
        if let data = try? Data(contentsOf: url) {
            let packed = data.count <= 2 << 20 ? (try? (data as NSData).compressed(using: .lzfse))?.length : nil
            let text = packed == nil ? nil : String(data: data, encoding: .utf8)
            file = ScriptFile(checksum: PluginChecksum.sha256(data), text: text, compressed: text == nil ? .max : packed ?? .max)
        }
        scriptFiles[url.path] = (stamp, file)
        return file
    }

    /// The file's text while the budget lasts, first come first served.
    static func take(_ file: ScriptFile?, used: inout Int, budget: Int) -> String? {
        guard let file, let text = file.text, file.compressed <= budget - used else { return nil }
        used += file.compressed
        return text
    }

    /// Writes a script that arrived from another device, unless the file already holds it. True when it wrote.
    @discardableResult static func write(_ text: String, to file: URL) -> Bool {
        let data = Data(text.utf8)
        guard (try? Data(contentsOf: file)) != data else { return false }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: file, options: .atomic)
            return true
        } catch {
            Diagnostics.shared.failure("icloud", "write synced script", error)
            return false
        }
    }
}

