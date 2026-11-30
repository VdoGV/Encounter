import SwiftUI
import TVCore

/// One badge: the pack's artwork (embedded WebP or a remote image) when it loads, otherwise a coloured pill made
/// from the rule's text and colours.
struct ResourceBadgeImage: View {
    let filter: BadgeFilter
    @State private var image: CGImage?

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 1).resizable().scaledToFit()
            } else {
                Text(filter.name)
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(Color(hex: filter.textColor) ?? .white)
                    .padding(.horizontal, 4).padding(.vertical, 2)
                    .background(Color(hex: filter.tagColor, or: .black.opacity(0.5)))
                    .overlay {
                        if let border = Color(hex: filter.borderColor) {
                            Capsule().strokeBorder(border, lineWidth: 1)
                        }
                    }
                    .clipShape(Capsule())
            }
        }
        .task(id: filter.imageURL) {
            guard let address = filter.imageURL, !address.isEmpty else { return }
            let decoded: CGImage?
            if address.hasPrefix("data:") {
                decoded = await Self.decodeEmbedded(address)
            } else if address.lowercased().hasSuffix(".svg") {
                #if !os(tvOS)
                if let data = await Self.download(address) {
                    decoded = await SVGRasterizer.shared.rasterize(data, url: address)
                } else {
                    decoded = nil
                }
                #else
                decoded = nil
                #endif
            } else if let url = URL(string: address) {
                decoded = await TMDBArtwork.load(url, maxPixels: 320)
            } else {
                decoded = nil
            }
            if let decoded, !Task.isCancelled { image = decoded }
        }
    }

    /// Downloads the raw badge artwork. SVG rules are rasterized by `SVGRasterizer`; other formats go
    /// straight to ImageIO, so keep the bytes here instead of a decoded CGImage.
    private static func download(_ address: String) async -> Data? {
        guard let url = URL(string: address) else { return nil }
        return try? await URLSession.shared.data(from: url).0
    }

    /// Decodes an embedded `data:image/…;base64,…` badge. Self-contained packs use this so badges work offline
    /// and never depend on the pack author's image host. Results are cached by the whole data string.
    private static let embeddedCache: NSCache<NSString, EmbeddedBadgeBox> = {
        let cache = NSCache<NSString, EmbeddedBadgeBox>()
        cache.countLimit = 64
        return cache
    }()
    final class EmbeddedBadgeBox: @unchecked Sendable { let image: CGImage; init(_ image: CGImage) { self.image = image } }

    private static func decodeEmbedded(_ address: String) async -> CGImage? {
        let key = address as NSString
        if let hit = embeddedCache.object(forKey: key) { return hit.image }
        guard let comma = address.firstIndex(of: ","),
              let data = Data(base64Encoded: String(address[address.index(after: comma)...])),
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 320,
                kCGImageSourceShouldCacheImmediately: true,
              ] as CFDictionary) else { return nil }
        let box = EmbeddedBadgeBox(cg)
        embeddedCache.setObject(box, forKey: key)
        return cg
    }
}

/// The matched badges in a row, in pack/group/rule order.
struct ResourceBadgeRow: View {
    let matches: [BadgeMatch]
    var height: CGFloat = 22

    var body: some View {
        HStack(spacing: 6) {
            ForEach(matches) { match in
                ResourceBadgeImage(filter: match.filter)
                    .frame(height: height)
            }
        }
    }
}

extension Color {
    /// Parses the pack's `#RRGGBB` / `#RRGGBBAA` colours; nil for missing or fully transparent values.
    init?(hex: String?) {
        guard let hex, hex.hasPrefix("#") else { return nil }
        let value = String(hex.dropFirst())
        guard [6, 8].contains(value.count), let number = UInt64(value, radix: 16) else { return nil }
        let r = Double((number >> (value.count == 8 ? 24 : 16)) & 0xFF) / 255
        let g = Double((number >> (value.count == 8 ? 16 : 8)) & 0xFF) / 255
        let b = Double((number >> (value.count == 8 ? 8 : 0)) & 0xFF) / 255
        let a = value.count == 8 ? Double(number & 0xFF) / 255 : 1
        guard a > 0 else { return nil }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
    init(hex: String?, or fallback: Color) {
        self = Color(hex: hex) ?? fallback
    }
}
