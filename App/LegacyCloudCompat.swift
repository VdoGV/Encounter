import SwiftUI
import TVCore

// Compatibility shells for the removed comic/music modules still referenced by Cloud Files.
// They keep those entry points inert instead of reintroducing the deleted features.

struct CloudComicRequest: Equatable {
    init<T>(comic: T) {}
    init<T>(comic: T, picture: Any?) {}
}

enum CloudComics {
    static func reads(_ files: [CloudFile]) -> Bool { false }
}

enum ComicFiles {
    static func comic(folder: String, name: String, in drive: CloudFilesDrive, parent: String) -> Int { 0 }
    static func comic(archive: CloudFile, in drive: CloudFilesDrive, folder: String) -> Int { 0 }
}

struct CloudComicsContinue: View {
    let onPick: (CloudComicRequest) -> Void
    init(drive: CloudFilesDrive, folder: String, onPick: @escaping (CloudComicRequest) -> Void) {
        self.onPick = onPick
    }
    var body: some View { EmptyView() }
}

extension View {
    func cloudComicReader(_ request: Binding<CloudComicRequest?>) -> some View { self }
}

extension CloudFile {
    var isComicArchive: Bool { false }
    var isComicBook: Bool { false }
}

enum MusicCloudFiles {
    static func isSong(_ file: CloudFile, in drive: CloudFilesDrive) -> Bool { false }
    static func tracks(_ files: [CloudFile], in drive: CloudFilesDrive) -> [Int]? { nil }
    static func tracks(inFolder id: String, of drive: CloudFilesDrive) async throws -> [Int] { [] }
}

struct MusicPlaylistMenu: View {
    init(tracks: [Int]) {}
    init(tracks: [Int], load: @escaping () async -> [Int]) {}
    var body: some View { EmptyView() }
}
