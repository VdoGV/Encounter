import SwiftUI
import TVCore

struct DiscoverSearchRow: View {
    @Environment(\.colorScheme) private var colorScheme
    let item: TMDBCatalog.Item
    var body: some View {
        HStack(spacing: 10) {
            PosterImage(url: item.poster).frame(width: 80, height: 120).clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 5) {
                Text(item.displayName).font(.system(size: 17, weight: .bold)).lineLimit(1)
                Text(([L10n.text(item.mediaType == .tv ? "Series" : "Movies"), item.year.map(String.init), item.genreNames.isEmpty ? nil : item.genreNames.replacingOccurrences(of: " / ", with: " · ")]).compactMap { $0 }.joined(separator: " · "))
                    .font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1)
                CatalogRatings(item: item, size: 14).frame(minHeight: 18)
                Text(item.overview.isEmpty ? " " : item.displayOverview).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(2).lineSpacing(2)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(.trailing, 4)
        }.padding(8).frame(height: 136)
            .background(.white.opacity(colorScheme == .dark ? 0.10 : 0.54), in: RoundedRectangle(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(colorScheme == .dark ? 0.07 : 0.45), lineWidth: 0.5) }
            .contentShape(RoundedRectangle(cornerRadius: 20))
    }
}

struct DiscoverSearchAtmosphere: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var started = Date()
    var body: some View {
        GeometryReader { geometry in
            // A drift this slow needs no more than 15 frames a second, and soft-edged gradients look like the
            // blurred ellipses they replace: two full-screen blurs redrawn at the display's rate kept the GPU
            // busy for as long as the page was open (issue #368).
            TimelineView(.animation(minimumInterval: 1.0 / 15, paused: reduceMotion)) { timeline in
                let shift = reduceMotion ? 0 : Self.shift(timeline.date.timeIntervalSince(started))
                ZStack {
                    (scheme == .dark ? Color(red: 0.22, green: 0.19, blue: 0.26) : Color(red: 0.96, green: 0.95, blue: 0.99))
                    Self.glow(Color(red: 0.60, green: 0.52, blue: 0.77).opacity(scheme == .dark ? 0.18 : 0.22),
                              width: geometry.size.width * 1.8, height: geometry.size.height * 0.95, blur: 90)
                        .offset(x: -90 + 160 * shift, y: -50 - 120 * shift)
                    Self.glow(Color(red: 1, green: 0.62, blue: 0.70).opacity(scheme == .dark ? 0.10 : 0.20),
                              width: geometry.size.width * 1.3, height: geometry.size.height * 0.8, blur: 100)
                        .offset(x: 90 - 190 * shift, y: 270 - 160 * shift)
                }
            }
        }.discoverFullBleed().allowsHitTesting(false)
    }

    /// An ellipse of this size as if blurred by `blur`: a gradient that falls off as a Gaussian blur does, from
    /// solid inside to clear three blur radii past the edge.
    private static func glow(_ color: Color, width: CGFloat, height: CGFloat, blur: CGFloat) -> some View {
        let half = min(width, height) / 2, reach = half + blur * 3
        let stops = (0...12).map { step in
            let location = Double(step) / 12
            // How far past the ellipse's edge this stop lies, in blur radii.
            let outside = (location * reach - half) / blur
            return Gradient.Stop(color: color.opacity(0.5 * erfc(outside / 2.squareRoot())), location: location)
        }
        return EllipticalGradient(stops: stops, center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5)
            // Drawn past the ellipse's frame, as the blur was, without changing the layout.
            .frame(width: width + blur * 6, height: height + blur * 6).frame(width: width, height: height)
    }

    /// 0 to 1 and back every 32 s, eased in and out as the 16 s `easeInOut` it replaces.
    private static func shift(_ elapsed: TimeInterval) -> CGFloat {
        let phase = elapsed.truncatingRemainder(dividingBy: 32) / 16
        let t = phase <= 1 ? phase : 2 - phase
        return t * t * (3 - 2 * t)
    }
}
