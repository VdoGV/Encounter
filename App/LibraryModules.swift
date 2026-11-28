#if os(iOS)
import SwiftUI
import TVCore

/// The Library as modules (Encounter): one card per subscription, in the manner of the Rex module list — a rounded
/// icon, the subscription's name, a line about it and where it comes from, and a chevron. Opening a card shows that
/// subscription's sources alone, with Hide or Show Sources in that module's own top-right corner.
struct LibraryModulesView: View {
    @Environment(Store.self) private var store
    @State private var adding = false

    private var modules: [SourceGroup] {
        store.sourceGroups(includeHidden: true).filter { group in
            if case .subscription = group.kind { return true }
            return false
        }
    }

    private func origin(of group: SourceGroup) -> String {
        if case .subscription(let origin) = group.kind { return origin }
        return ""
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(modules) { group in
                    RouteLink {
                        ModuleSourcesView(address: origin(of: group), title: group.title)
                    } label: {
                        ModuleRow(title: group.title,
                                  subtitle: L10n.text("共 %lld 个源", group.sites.count),
                                  address: origin(of: group))
                    }
                }
            }
            .pageContainer()
        }
        .screenBackdrop()
        .screenTitle(L10n.text("Library"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { adding = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel(L10n.text("Add Subscription"))
                    .accessibilityIdentifier("library.add")
            }
        }
        .sheet(isPresented: $adding) { AddSubscriptionSheet() }
    }
}

/// One module card: icon, name, a line under it, and the address it came from.
private struct ModuleRow: View {
    let title: String
    let subtitle: String
    let address: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Brand.onAccent)
                .frame(width: 46, height: 46)
                .background(Brand.accent.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 16, weight: .semibold)).lineLimit(1)
                Text(subtitle).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                Text(L10n.text("来源：%@", address))
                    .font(.caption).foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
        }
        .padding(12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.6)
        }
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// One subscription's sources: the module card's page. Hide or Show Sources sits in its top-right corner.
struct ModuleSourcesView: View {
    @Environment(Store.self) private var store
    /// The subscription's address, as its group names it.
    let address: String
    let title: String
    @State private var choosingHidden = false

    private var originURL: URL? { URL(string: address) }

    private var sites: [Site] {
        store.sourceGroups(includeHidden: false).first { group in
            if case .subscription(let other) = group.kind { return other == address }
            return false
        }?.sites ?? []
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Layout.cardColumns, spacing: Layout.cardSpacing) {
                ForEach(sites) { site in
                    if let originURL {
                        RouteLink {
                            SiteView(site: site, origin: originURL, jarURL: store.subscription?.spiderURL)
                        } label: {
                            SiteCard(site: site)
                        }
                        .tileButton()
                    }
                }
            }
            .pageContainer()
        }
        .screenBackdrop()
        .screenTitle(L10n.text(title))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { choosingHidden = true } label: { Image(systemName: "eye.slash") }
                    .accessibilityLabel(L10n.text("Hidden Sources"))
                    .accessibilityIdentifier("module.hiddenSources")
            }
        }
        .sheet(isPresented: $choosingHidden) { HiddenSourcesEditor(only: address) }
    }
}
#endif
