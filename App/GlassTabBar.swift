#if os(iOS)
import SwiftUI
import TVCore

/// The phone's bottom navigation bar, drawn to match the frosted floating capsule: outline icons over small bold
/// labels, with the selected tab sitting on a lighter glass pill inside the bar.
struct GlassPhoneTabBar: View {
    let items: [AppSection]
    @Binding var selection: AppSection
    var showsLabels: Bool = true
    var badge: (AppSection) -> String? = { _ in nil }

    @Namespace private var pill

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items) { item in
                let active = selection == item
                Button {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) { selection = item }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: Self.icon(item))
                            .font(.system(size: active ? 21 : 20, weight: active ? .semibold : .medium))
                            .symbolRenderingMode(.monochrome)
                            .frame(height: 24)
                            .overlay(alignment: .topTrailing) {
                                if let text = badge(item), !text.isEmpty {
                                    Circle().fill(Brand.accent).frame(width: 7, height: 7).offset(x: 5, y: -1)
                                }
                            }
                        if showsLabels {
                            Text(item.title)
                                .font(.system(size: 10.5, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    .foregroundStyle(active ? Color.primary : Color.primary.opacity(0.72))
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background {
                        if active {
                            Capsule(style: .continuous)
                                .fill(Color.white.opacity(0.62))
                                .overlay(Capsule(style: .continuous).fill(.ultraThinMaterial).opacity(0.55))
                                .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.65), lineWidth: 1))
                                .shadow(color: .black.opacity(0.08), radius: 10, y: 3)
                                .matchedGeometryEffect(id: "glass.pill", in: pill)
                        }
                    }
                    .contentShape(.rect(cornerRadius: 28))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(active ? [.isSelected] : [])
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 6)
        .background {
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(Capsule(style: .continuous).fill(Color.white.opacity(0.38)))
                .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.55), lineWidth: 1))
                .shadow(color: .black.opacity(0.20), radius: 20, y: 8)
        }
        .environment(\.colorScheme, colorScheme)
        .padding(.horizontal, 18)
        .padding(.bottom, 2)
    }

    /// The bar reads as a light surface over anything beneath it, as in the reference.
    private var colorScheme: ColorScheme { .light }

    /// Outline symbols, as the reference bar uses.
    static func icon(_ item: AppSection) -> String {
        switch item {
        case .discover: return "house"
        case .home: return "tv"
        case .sites, .files: return "square.stack.3d.up"
        case .search: return "magnifyingglass"
        case .settings: return "slider.horizontal.3"
        case .live: return "play.tv"
        case .favorites: return "heart"
        case .history: return "clock"
        case .downloads: return "arrow.down.circle"
        case .more: return "ellipsis"
        default: return item.icon
        }
    }
}
#endif