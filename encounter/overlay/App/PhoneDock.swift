#if os(iOS)
import SwiftUI
import TVCore

/// Upward-drag distance (points) that maps to a fully folded dock.
private let dockFoldDistance: CGFloat = 200

/// The iPhone's own bar: Discover, Me, Library and Settings in one capsule, Search floating beside it, so the
/// two shapes read across the bottom like a horizontal exclamation mark (— ! ). It replaces the system tab bar,
/// which `RootView` hides while `tabs` still holds every page the app can switch to.
///
/// While the viewer drags content upward the capsule folds: the icon of the page being viewed slides left into
/// the Discover slot (its icon stays the one for that page), the other icons fade, and the capsule shrinks down
/// to that single icon + Search — the iOS 26 minimising-tab-bar look, drawn by us because the system one is
/// hidden here (`dockScrollTracking` drives continuous `fold`).
struct PhoneDock: View {
    @Binding var selection: AppSection
    /// Continuous fold progress: 0 = full capsule, 1 = compact (current page's icon in the Discover slot).
    @Binding var fold: CGFloat
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    /// The section whose icon survives the fold: the one being viewed, or Discover when off-dock.
    private var foldSection: AppSection {
        AppSection.phoneDockBar.contains(selection) ? selection : .discover
    }

    /// Slot index of that section (0 = Discover). The icon slides left by this many slots when folding.
    private var foldIndex: Int {
        AppSection.phoneDockBar.firstIndex(of: foldSection) ?? 0
    }

    private static let slotWidth: CGFloat = 64
    private static let slotHeight: CGFloat = 56
    private static let hPad: CGFloat = 6
    private static let vPad: CGFloat = 2
    private static let fullWidth = slotWidth * 4 + hPad * 2
    // Compact capsule holds one icon; close to a circle at the Discover slot.
    private static let compactWidth = slotWidth + hPad * 2

    var body: some View {
        HStack(spacing: 10) {
            // The outer slot keeps its full width so Search stays fixed in place; only the inner capsule
            // narrows. Its left edge stays put so the surviving icon lands where Discover used to be.
            ZStack(alignment: .leading) {
                // Animating glass background.
                Capsule()
                    .fill(glass)
                    .overlay(Capsule().strokeBorder(rim, lineWidth: 0.6))
                    .frame(width: capsuleWidth, height: Self.slotHeight + Self.vPad * 2)
                    .shadow(color: .black.opacity(scheme == .dark ? 0.36 : 0.16), radius: 18, y: 8)

                // Full-width row of icons. The current one slides left into slot 0; the rest fade out.
                HStack(spacing: 0) {
                    ForEach(AppSection.phoneDockBar) { section in
                        capsuleItem(section)
                            .frame(width: Self.slotWidth, height: Self.slotHeight)
                            .opacity(section == foldSection ? 1 : 1 - fold)
                            .offset(x: section == foldSection ? -CGFloat(foldIndex) * Self.slotWidth * fold : 0)
                            .allowsHitTesting(section == foldSection || fold < 0.5)
                    }
                }
                .frame(width: Self.fullWidth, height: Self.slotHeight, alignment: .leading)
                .padding(.horizontal, Self.hPad)
                .frame(width: capsuleWidth, height: Self.slotHeight + Self.vPad * 2, alignment: .leading)
                .clipShape(Capsule())
            }
            .frame(width: Self.fullWidth, height: Self.slotHeight + Self.vPad * 2, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { if fold >= 0.5 { withAnimation(.smooth(duration: 0.3)) { fold = 0 } } }

            // Search never moves or scales — only the four capsule buttons fold.
            searchButton
                .background(glass, in: Circle())
                .overlay(Circle().strokeBorder(rim, lineWidth: 0.6))
                .shadow(color: .black.opacity(scheme == .dark ? 0.36 : 0.16), radius: 18, y: 8)
        }
        .animation(.smooth(duration: 0.28), value: selection)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.text("Navigation"))
    }

    /// Capsule width interpolates full → compact as fold goes 0 → 1.
    private var capsuleWidth: CGFloat {
        Self.fullWidth - (Self.fullWidth - Self.compactWidth) * fold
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
        VStack(spacing: 3) {
            Image(systemName: section.icon)
                .font(.system(size: 22, weight: selected ? .bold : .medium))
                .symbolRenderingMode(.hierarchical)
            Text(shortTitle(section))
                .font(.system(size: 11, weight: selected ? .semibold : .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(selected ? Brand.accent : Color.primary.opacity(0.62))
        .frame(width: Self.slotWidth, height: Self.slotHeight)
        .background {
            if selected {
                // Fade the inner highlight as the capsule folds into the single icon.
                Capsule()
                    .fill(Brand.accent.opacity(differentiateWithoutColor ? 0.3 : 0.16 * (1 - fold)))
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
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(selected ? Brand.accent : Color.primary.opacity(0.7))
                .frame(width: 58, height: 58)
                .contentShape(Circle())
        }
        .buttonStyle(DockPressStyle())
        .accessibilityLabel(AppSection.search.title)
    }

    private func choose(_ section: AppSection) {
        // Tapping the already-current icon is how a folded dock re-expands.
        if section == selection {
            if fold >= 0.5 { withAnimation(.smooth(duration: 0.3)) { fold = 0 } }
            return
        }
        UISelectionFeedbackGenerator().selectionChanged()
        selection = section
        withAnimation(.smooth(duration: 0.3)) { fold = 0 }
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
    /// Fold the phone dock on a predominantly *vertical* drag: up folds, down unfolds, either smooth and
    /// proportional to distance. Horizontal swipes are ignored so they never shrink the bar. A simultaneous
    /// gesture lets the page's own ScrollView keep scrolling. The system `tabBarMinimizeBehavior` can't drive
    /// our custom dock (the system bar is hidden), so this stands in for it.
    @ViewBuilder func dockScrollTracking(_ fold: Binding<CGFloat>, enabled: Bool = true) -> some View {
        if enabled {
            modifier(DockScrollTracker(fold: fold))
        } else {
            self
        }
    }
}

/// Tracks the gesture with an anchor fold captured at the start, so both directions animate smoothly and a
/// horizontal swipe is discarded. Reset on end via `onEnded`.
private struct DockScrollTracker: ViewModifier {
    @Binding var fold: CGFloat
    /// Sentinel (negative) means no gesture is active.
    @State private var anchorFold: CGFloat = -1
    @State private var verticalOnly = true
    /// A swipe starting in the bottom system-gesture strip is the OS "switch app / go home" gesture;
    /// it must never fold the dock.
    @State private var ignoreGesture = false

    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 40, coordinateSpace: .global)
                .onChanged { value in
                    if anchorFold < 0 {
                        // Global coordinates: detect the OS app-switch strip at the very bottom.
                        let fromBottom = UIScreen.main.bounds.height - value.startLocation.y
                        ignoreGesture = fromBottom <= 76
                        anchorFold = fold
                        verticalOnly = abs(value.translation.height) >= abs(value.translation.width)
                    }
                    guard verticalOnly, !ignoreGesture else { return }
                    // Up (negative dy) increases fold, down decreases it, relative to where the gesture began.
                    let target = min(1, max(0, anchorFold - value.translation.height / dockFoldDistance))
                    if target != fold { fold = target }
                }
                .onEnded { _ in
                    if !ignoreGesture {
                        let target: CGFloat = fold > 0.5 ? 1 : 0
                        withAnimation(.smooth(duration: 0.32)) { fold = target }
                    }
                    anchorFold = -1
                    verticalOnly = true
                    ignoreGesture = false
                }
        )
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
