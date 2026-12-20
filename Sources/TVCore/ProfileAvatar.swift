import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// The viewer's own avatar picture (#4038), kept on this device in a file of the profile it belongs to.
/// The account's Telegram picture stays the fallback; this only replaces what the app draws.
public enum ProfileAvatar {
    static var root: URL {
        #if os(tvOS)
        // tvOS apps have no persistent Application Support; Caches is what they keep.
        URL.cachesDirectory.appending(path: "com.tvbox.yingxia/Avatars", directoryHint: .isDirectory)
        #else
        URL.applicationSupportDirectory.appending(path: "com.tvbox.yingxia/Avatars", directoryHint: .isDirectory)
        #endif
    }
    /// Posted after a picture is saved or removed, so every place that draws it loads it again.
    public static let changed = Notification.Name("ProfileAvatar.changed")

    public static func file(profileID: String) -> URL { root.appending(path: profileID + ".jpg") }

    /// The picked picture's data (JPEG, HEIC, PNG…) as a JPEG at most 512 pixels on its longer side;
    /// nil when it isn't an image.
    public static func prepare(_ data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = downsampled(source, maxPixels: 512) else { return nil }
        let output = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: 0.82] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return output as Data
    }

    private static func downsampled(_ source: CGImageSource, maxPixels: Int) -> CGImage? {
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                        kCGImageSourceCreateThumbnailWithTransform: true,
                                        kCGImageSourceThumbnailMaxPixelSize: maxPixels,
                                        kCGImageSourceShouldCacheImmediately: true]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    public static func save(_ jpeg: Data, profileID: String) throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try jpeg.write(to: file(profileID: profileID), options: .atomic)
        NotificationCenter.default.post(name: changed, object: profileID)
    }

    /// The saved picture, decoded; nil when the profile has none. Off the main thread by the caller.
    public static func load(profileID: String) -> CGImage? {
        guard let data = try? Data(contentsOf: file(profileID: profileID)) else { return nil }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return downsampled(source, maxPixels: 512)
    }

    public static func exists(profileID: String) -> Bool { FileManager.default.fileExists(atPath: file(profileID: profileID).path) }

    public static func remove(profileID: String) {
        try? FileManager.default.removeItem(at: file(profileID: profileID))
        NotificationCenter.default.post(name: changed, object: profileID)
    }
}
