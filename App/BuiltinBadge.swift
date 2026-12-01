import SwiftUI
import TVCore

/// A badge the app draws itself from one of the video's own parameters (HW, SDR, H264, 4K …), so every
/// parameter gets a badge even with no imported pack. Imported Badge Packs override the artwork for the
/// parameters they match; the built-in badge is the fallback for everything else.
struct BadgePresentation: Identifiable, Sendable {
    /// The parameter short tag, e.g. "4K" or "SDR"; also the built-in badge's label.
    let tag: String
    /// An imported pack rule that matched this tag, whose artwork replaces the built-in badge; nil means draw it.
    let match: BadgeMatch?
    var id: String { "\(tag)|\(match?.id ?? "builtin")" }
}

/// The built-in badge for a parameter: a short title and a gradient. No image files, no network, no SVG —
/// drawn in code so it always appears the moment a parameter is read.
struct BuiltinBadge {
    let title: String
    let colors: [Color]
}

enum BuiltinBadgeCatalog {
    /// Maps a `PlaybackInfo.badges` short tag to its built-in look. Longer/specific tags are matched first
    /// (Dolby Vision before HDR, resolution before generic "P" suffixes).
    static func badge(for tag: String) -> BuiltinBadge {
        let key = tag.uppercased()
        // Dolby Vision carries its profile ("DV P8") or a repackaged base ("DV P7→HDR10").
        if key.hasPrefix("DV") { return BuiltinBadge(title: tag, colors: [Color(hex: "#F5C542") ?? .yellow, Color(hex: "#B8790B") ?? .orange]) }
        if key.contains("HDR10") || key == "HDR" { return BuiltinBadge(title: tag, colors: [Color(hex: "#8E5BF0") ?? .purple, Color(hex: "#4B2DA6") ?? .indigo]) }
        if key == "HLG" { return BuiltinBadge(title: tag, colors: [Color(hex: "#F08A2E") ?? .orange, Color(hex: "#C2561A") ?? .red]) }
        if key == "SDR" { return BuiltinBadge(title: tag, colors: [Color(hex: "#5B7A99") ?? .blue, Color(hex: "#334D69") ?? .blue]) }
        if key == "HW" { return BuiltinBadge(title: tag, colors: [Color(hex: "#3EA1F5") ?? .blue, Color(hex: "#1E5FC4") ?? .blue]) }
        if key == "SW" { return BuiltinBadge(title: tag, colors: [Color(hex: "#8A94A6") ?? .gray, Color(hex: "#5A6472") ?? .gray]) }
        if key == "H264" { return BuiltinBadge(title: tag, colors: [Color(hex: "#37B7C3") ?? .cyan, Color(hex: "#1C7A8A") ?? .cyan]) }
        if key == "H265" { return BuiltinBadge(title: tag, colors: [Color(hex: "#3E9FE0") ?? .blue, Color(hex: "#2266AE") ?? .blue]) }
        if key == "AV1" { return BuiltinBadge(title: tag, colors: [Color(hex: "#A76BF0") ?? .purple, Color(hex: "#6E3BC4") ?? .purple]) }
        if key.hasPrefix("VP") || key == "MPEG4" || key == "MPEG2" || key == "PRORES" {
            return BuiltinBadge(title: tag, colors: [Color(hex: "#5F9EE8") ?? .blue, Color(hex: "#3569AE") ?? .blue])
        }
        // Resolution: 4K/8K gold, 2K silver, then the "…P" heights.
        if key == "4K" || key == "8K" { return BuiltinBadge(title: tag, colors: [Color(hex: "#F0B429") ?? .orange, Color(hex: "#B8770E") ?? .orange]) }
        if key == "2K" { return BuiltinBadge(title: tag, colors: [Color(hex: "#B7C3D0") ?? .gray, Color(hex: "#7D8B9B") ?? .gray]) }
        if key.hasSuffix("P") || key.hasSuffix("I") {
            return BuiltinBadge(title: tag, colors: [Color(hex: "#6C7C8F") ?? .gray, Color(hex: "#414E5D") ?? .gray])
        }
        // Subtitle languages.
        if ["简中", "繁中", "中文", "EN", "JP", "KR"].contains(tag) || ["简中", "繁中", "中文"].contains(key) {
            return BuiltinBadge(title: tag, colors: [Color(hex: "#3EC98C") ?? .green, Color(hex: "#1B8A5C") ?? .green])
        }
        // Containers / formats.
        if ["MP4", "MKV", "HLS", "TS", "MOV", "AVI", "FLV", "WEBM"].contains(key) {
            return BuiltinBadge(title: tag, colors: [Color(hex: "#7E8AA0") ?? .gray, Color(hex: "#4E596C") ?? .gray])
        }
        if key.hasSuffix("FPS") { return BuiltinBadge(title: tag, colors: [Color(hex: "#2FBFA8") ?? .teal, Color(hex: "#158273") ?? .teal]) }
        if key.hasSuffix("MBPS") || key.hasSuffix("KBPS") {
            return BuiltinBadge(title: tag, colors: [Color(hex: "#9B6CE8") ?? .purple, Color(hex: "#6940B4") ?? .purple])
        }
        return BuiltinBadge(title: tag, colors: [Color(hex: "#66758A") ?? .gray, Color(hex: "#42505F") ?? .gray])
    }
}

/// A built-in badge drawn as a small gradient capsule. `height` follows the player's badge metric so it
/// scales between iPhone and Apple TV.
struct BuiltinBadgeView: View {
    let tag: String
    var height: CGFloat = 22

    private var badge: BuiltinBadge { BuiltinBadgeCatalog.badge(for: tag) }

    var body: some View {
        Text(badge.title)
            .font(.system(size: max(8, height * 0.58), weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 1, y: 0.5)
            .lineLimit(1)
            .padding(.horizontal, height * 0.42)
            .frame(height: height)
            .background(LinearGradient(colors: badge.colors, startPoint: .top, endPoint: .bottom))
            .clipShape(Capsule())
            .overlay { Capsule().strokeBorder(Color.white.opacity(0.3), lineWidth: 0.8) }
    }
}
