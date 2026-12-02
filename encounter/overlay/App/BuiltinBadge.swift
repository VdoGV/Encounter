import SwiftUI
import TVCore

/// A badge the app draws itself from one of the video's own parameters (HW, SDR, H264, 4K …), so every
/// parameter gets a badge even with no imported pack. Imported Badge Packs override the artwork for the
/// parameters they match; the built-in badge is the fallback for everything else.
struct BadgePresentation: Identifiable, Sendable, Equatable {
    /// The parameter short tag, e.g. "4K" or "SDR"; also the built-in badge's label.
    let tag: String
    /// An imported pack rule that matched this tag, whose artwork replaces the built-in badge; nil means draw it.
    let match: BadgeMatch?
    var id: String { "\(tag)|\(match?.id ?? "builtin")" }

    /// Compare by identity so `.animation(value:)` can observe badge changes without requiring BadgeMatch: Equatable.
    static func == (lhs: BadgePresentation, rhs: BadgePresentation) -> Bool { lhs.id == rhs.id }
}

/// A built-in badge in the reference player's style: a bold title with a smaller english subtitle, drawn as
/// white outlined text over the video (no solid colour block). This is why it reads as a polished "4K / ULTRA HD"
/// rather than a coloured pill.
struct BuiltinBadge {
    /// Main line, e.g. "4K", "H.264", "简中".
    let title: String
    /// Small caption under the title, e.g. "ULTRA HD", "AVC", "CHS". Nil hides the caption.
    let subtitle: String?
}

enum BuiltinBadgeCatalog {
    /// Maps a `PlaybackInfo.badges` short tag to its built-in look. Longer/specific tags are matched first
    /// (Dolby Vision before HDR, resolution before generic "P" suffixes).
    static func badge(for tag: String) -> BuiltinBadge {
        let key = tag.uppercased()
        // Dolby Vision carries its profile ("DV P8") or a repackaged base ("DV P7→HDR10").
        if key.hasPrefix("DV") { return BuiltinBadge(title: tag, subtitle: "DOLBY VISION") }
        if key.contains("HDR10") { return BuiltinBadge(title: tag, subtitle: "HDR10") }
        if key == "HDR" { return BuiltinBadge(title: tag, subtitle: "HIGH DYNAMIC RANGE") }
        if key == "HLG" { return BuiltinBadge(title: tag, subtitle: "HYBRID LOG-GAMMA") }
        if key == "SDR" { return BuiltinBadge(title: tag, subtitle: "STANDARD DYNAMIC RANGE") }
        if key == "HW" { return BuiltinBadge(title: tag, subtitle: "HARDWARE") }
        if key == "SW" { return BuiltinBadge(title: tag, subtitle: "SOFTWARE") }
        // Video codecs: show the dotted form and the familiar industry short name.
        if key == "H264" { return BuiltinBadge(title: "H.264", subtitle: "AVC") }
        if key == "H265" { return BuiltinBadge(title: "H.265", subtitle: "HEVC") }
        if key == "AV1" { return BuiltinBadge(title: "AV1", subtitle: "AV1") }
        if key.hasPrefix("VP") { return BuiltinBadge(title: tag, subtitle: nil) }
        if key == "MPEG4" { return BuiltinBadge(title: "MPEG-4", subtitle: "MPEG-4") }
        if key == "MPEG2" { return BuiltinBadge(title: "MPEG-2", subtitle: "MPEG-2") }
        if key == "PRORES" { return BuiltinBadge(title: "PRORES", subtitle: nil) }
        // Resolution: the marketing name as the caption.
        if key == "4K" { return BuiltinBadge(title: "4K", subtitle: "ULTRA HD") }
        if key == "8K" { return BuiltinBadge(title: "8K", subtitle: "ULTRA HD 8K") }
        if key == "2K" { return BuiltinBadge(title: "2K", subtitle: "QUAD HD") }
        if key == "1080P" { return BuiltinBadge(title: "1080P", subtitle: "FULL HD") }
        if key == "720P" { return BuiltinBadge(title: "720P", subtitle: "HD") }
        if key.hasSuffix("P") || key.hasSuffix("I") { return BuiltinBadge(title: tag, subtitle: nil) }
        // Subtitle languages.
        if tag == "简中" { return BuiltinBadge(title: "简中", subtitle: "CHS") }
        if tag == "繁中" { return BuiltinBadge(title: "繁中", subtitle: "CHT") }
        if tag == "中文" { return BuiltinBadge(title: "中文", subtitle: "CHI") }
        if key == "EN" { return BuiltinBadge(title: "EN", subtitle: "ENG") }
        if key == "JP" { return BuiltinBadge(title: "JP", subtitle: "JPN") }
        if key == "KR" { return BuiltinBadge(title: "KR", subtitle: "KOR") }
        // Containers / formats.
        if key == "MP4" { return BuiltinBadge(title: "MP4", subtitle: "MPEG-4") }
        if key == "MKV" { return BuiltinBadge(title: "MKV", subtitle: "MATROSKA") }
        if key == "HLS" { return BuiltinBadge(title: "HLS", subtitle: "M3U8") }
        if key == "TS" { return BuiltinBadge(title: "TS", subtitle: "MPEG-TS") }
        if ["MOV", "AVI", "FLV", "WEBM"].contains(key) { return BuiltinBadge(title: tag, subtitle: nil) }
        // Audio codecs and channel layouts, now surfaced from the audio track.
        if key.contains("DOLBY") || key.contains("ATMOS") { return BuiltinBadge(title: tag, subtitle: "DOLBY AUDIO") }
        if key.contains("DTS") { return BuiltinBadge(title: tag, subtitle: "DTS AUDIO") }
        if ["AAC", "HE-AAC", "FLAC", "ALAC", "OPUS", "MP3", "PCM"].contains(key) {
            return BuiltinBadge(title: tag, subtitle: "AUDIO")
        }
        if key == "5.1" || key == "7.1" || key == "2.0" || key == "1.0" {
            return BuiltinBadge(title: tag, subtitle: "CHANNELS")
        }
        // Frame rate and bitrate.
        if key.hasSuffix("FPS") {
            return BuiltinBadge(title: tag.replacingOccurrences(of: "FPS", with: "", options: .caseInsensitive),
                                subtitle: "FPS")
        }
        if key.hasSuffix("MBPS") || key.hasSuffix("KBPS") { return BuiltinBadge(title: tag, subtitle: "BITRATE") }
        return BuiltinBadge(title: tag, subtitle: nil)
    }
}

/// A built-in badge drawn as white outlined text with an optional small caption. `height` follows the
/// player's badge metric so it scales between iPhone and Apple TV.
struct BuiltinBadgeView: View {
    let tag: String
    var height: CGFloat = 22

    private var badge: BuiltinBadge { BuiltinBadgeCatalog.badge(for: tag) }

    var body: some View {
        VStack(alignment: .center, spacing: 0) {
            Text(badge.title)
                .font(.system(size: max(9, height * 0.5), weight: .heavy, design: .default))
                .lineLimit(1)
            if let subtitle = badge.subtitle {
                Text(subtitle)
                    .font(.system(size: max(5, height * 0.26), weight: .semibold, design: .default))
                    .lineLimit(1)
                    .opacity(0.78)
            }
        }
        .foregroundStyle(.white)
        // Two tight shadows read as an outline over both bright and dark video frames.
        .shadow(color: .black.opacity(0.85), radius: 1.2, x: 0, y: 0.5)
        .shadow(color: .black.opacity(0.5), radius: 3, x: 0, y: 0)
        .frame(height: height)
    }
}
