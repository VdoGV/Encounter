#if os(iOS)
import SwiftUI
import TVCore

/// The iPhone's own bar: Discover, Me, Library and Settings in one capsule, Search floating beside it, so the
/// two shapes read across the bottom like a horizontal exclamation mark (— ! ). It replaces the system tab bar,
/// which `RootView` hides while `tabs` still holds every page the app can switch to.
struct PhoneDock: View {
    @Binding var selection: AppSection
    /// Along press on Discover picks the video player or the music one.
    @AppStorage("encounterMusicMode") private var musicMode = false
    @State private var choosingPlayer = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                ForEach(AppSection.phoneDockBar) { section in
                    capsuleItem(section)
                }
            }
            .padding(5)
            .background(glass, in: Capsule())
            .overlay(Capsule().strokeBorder(rim, lineWidth: 0.6))
            .shadow(color: .black.opacity(scheme == .dark ? 0.36 : 0.16), radius: 18, y: 8)

            searchButton
                .background(glass, in: Circle())
                .overlay(Circle().strokeBorder(rim, lineWidth: 0.6))
                .shadow(color: .black.opacity(scheme == .dark ? 0.36 : 0.16), radius: 18, y: 8)
        }
        .confirmationDialog(L10n.text("切换播放器"), isPresented: $choosingPlayer, titleVisibility: .visible) {
            Button(L10n.text("影视")) { musicMode = false }
            Button(L10n.text("音乐")) { musicMode = true }
            Button(L10n.text("取消"), role: .cancel) {}
        }
        .animation(.snappy(duration: 0.22), value: selection)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.text("Navigation"))
    }

    private func capsuleItem(_ section: AppSection) -> some View {
        let selected = selection == section
        return Button {
            choose(section)
        } label: {
            VStack(spacing: 2) {
                Image(systemName: section.icon)
                    .font(.system(size: 19, weight: selected ? .bold : .medium))
                    .symbolRenderingMode(.hierarchical)
                Text(shortTitle(section))
                    .font(.system(size: 11, weight: selected ? .semibold : .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(selected ? Brand.accent : Color.primary.opacity(0.62))
            .frame(width: 74, height: 46)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(Brand.accent.opacity(differentiateWithoutColor ? 0.3 : 0.16))
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(DockPressStyle())
        .simultaneousGesture(LongPressGesture(minimumDuration: 2).onEnded { _ in
            if section == .discover {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                choosingPlayer = true
            }
        })
        .accessibilityLabel(section.title)
        .accessibilityAddTraits(selected ? AccessibilityTraits.isSelected : [])
    }

    private var searchButton: some View {
        let selected = selection == .search
        return Button {
            choose(.search)
        } label: {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(selected ? Brand.accent : Color.primary.opacity(0.7))
                .frame(width: 58, height: 52)
                .contentShape(Circle())
        }
        .buttonStyle(DockPressStyle())
        .accessibilityLabel(AppSection.search.title)
    }

    private func choose(_ section: AppSection) {
        guard section != selection else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        selection = section
    }

    /// Short names where the section's own title would not fit under an icon.
    private func shortTitle(_ section: AppSection) -> String {
        switch section {
        case .discover: L10n.text("Discover")
        case .me: L10n.text("Me")
        case .sites: L10n.text("Library")
        case .settings: L10n.text("Settings")
        default: section.title
        }
    }

    private var glass: AnyShapeStyle {
        if reduceTransparency {
            return scheme == .dark ? AnyShapeStyle(Color(white: 0.13)) : AnyShapeStyle(Color(white: 0.97))
        }
        return AnyShapeStyle(.ultraThinMaterial)
    }

    private var rim: Color {
        scheme == .dark ? .white.opacity(0.12) : .black.opacity(0.08)
    }
}

/// A small dip on press, so the dock answers the thumb even before the page changes.
private struct DockPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.snappy(duration: 0.14), value: configuration.isPressed)
    }
}
#endif
