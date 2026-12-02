#if os(iOS)
import SwiftUI
import TVCore

/// The iPhone's own bar: Discover, Me, Library and Settings in one capsule, Search floating beside it, so the
/// two shapes read across the bottom like a horizontal exclamation mark (— ! ). It replaces the system tab bar,
/// which `RootView` hides while `tabs` still holds every page the app can switch to.
///
/// While the viewer drags content upward the capsule folds away, leaving only a round button for the current
/// tab and Search — the same shape as iOS 26's minimising tab bar, but drawn by us because the system one is
/// hidden here (`dockScrollTracking` in RootView drives `collapsed`).
struct PhoneDock: View {
    @Binding var selection: AppSection
    /// True while the viewer is scrolling content up; the capsule folds to the current tab + Search.
    @Binding var collapsed: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    var body: some View {
        HStack(spacing: 8) {
            if collapsed {
                collapsedCurrentButton
            } else {
                HStack(spacing: 0) {
                    ForEach(AppSection.phoneDockBar) { section in
                        capsuleItem(section)
                    }
                }
                .padding(4)
                .background(glass, in: Capsule())
                .overlay(Capsule().strokeBorder(rim, lineWidth: 0.6))
                .shadow(color: .black.opacity(scheme == .dark ? 0.36 : 0.16), radius: 18, y: 8)
            }

            searchButton
                .background(glass, in: Circle())
                .overlay(Circle().strokeBorder(rim, lineWidth: 0.6))
                .shadow(color: .black.opacity(scheme == .dark ? 0.36 : 0.16), radius: 18, y: 8)
        }
        .animation(.snappy(duration: 0.22), value: collapsed)
        .animation(.snappy(duration: 0.22), value: selection)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.text("Navigation"))
    }

    /// The single round button left when the dock folds: the tab being viewed. A tap re-expands the bar.
    private var collapsedCurrentButton: some View {
        let section: AppSection = AppSection.phoneDockBar.contains(selection) ? selection : .discover
        return Button { collapsed = false } label: {
            Image(systemName: section.icon)
                .font(.system(size: 18, weight: .bold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Brand.accent)
                .frame(width: 46, height: 46)
                .contentShape(Circle())
        }
        .buttonStyle(DockPressStyle())
        .background(glass, in: Circle())
        .overlay(Circle().strokeBorder(rim, lineWidth: 0.6))
        .shadow(color: .black.opacity(scheme == .dark ? 0.36 : 0.16), radius: 18, y: 8)
        .accessibilityLabel(section.title)
    }

    private func capsuleItem(_ section: AppSection) -> some View {
        let selected = selection == section
        return Group {
            if section == .discover {
                // Discover is two buttons in one: a tap goes to it, a one-second hold opens the player menu and
                // nothing else. A Button here fired both, so holding also switched the page (Encounter).
                capsuleLabel(section, selected: selected)
                    .onTapGesture { choose(section) }
                    .onLongPressGesture(minimumDuration: 1) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        PlayerMenuState.shared.open()
                    }
            } else {
                Button { choose(section) } label: { capsuleLabel(section, selected: selected) }
                    .buttonStyle(DockPressStyle())
            }
        }
        .accessibilityLabel(section.title)
        .accessibilityAddTraits(selected ? AccessibilityTraits.isSelected : [])
    }

    private func capsuleLabel(_ section: AppSection, selected: Bool) -> some View {
        VStack(spacing: 2) {
            Image(systemName: section.icon)
                .font(.system(size: 17, weight: selected ? .bold : .medium))
                .symbolRenderingMode(.hierarchical)
            Text(shortTitle(section))
                .font(.system(size: 10, weight: selected ? .semibold : .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(selected ? Brand.accent : Color.primary.opacity(0.62))
        .frame(width: 56, height: 44)
        .background {
            if selected {
                Capsule()
                    .fill(Brand.accent.opacity(differentiateWithoutColor ? 0.3 : 0.16))
            }
        }
        .contentShape(Capsule())
    }

    private var searchButton: some View {
        let selected = selection == .search
        return Button {
            choose(.search)
        } label: {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(selected ? Brand.accent : Color.primary.opacity(0.7))
                .frame(width: 46, height: 46)
                .contentShape(Circle())
        }
        .buttonStyle(DockPressStyle())
        .accessibilityLabel(AppSection.search.title)
    }

    private func choose(_ section: AppSection) {
        guard section != selection else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        selection = section
        collapsed = false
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

extension View {
    /// Fold the phone dock into its compact shape while the viewer drags content upward, and restore it on a
    /// downward drag. A simultaneous gesture lets the page's own ScrollView keep scrolling as usual. The system
    /// `tabBarMinimizeBehavior` can't drive our custom dock (the system bar is hidden), so this stands in for it.
    @ViewBuilder func dockScrollTracking(_ collapsed: Binding<Bool>, enabled: Bool = true) -> some View {
        if enabled {
            simultaneousGesture(
                DragGesture(minimumDistance: 16)
                    .onChanged { value in
                        let dy = value.translation.height
                        if dy < -14, !collapsed.wrappedValue { collapsed.wrappedValue = true }
                        else if dy > 14, collapsed.wrappedValue { collapsed.wrappedValue = false }
                    }
            )
        } else {
            self
        }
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
