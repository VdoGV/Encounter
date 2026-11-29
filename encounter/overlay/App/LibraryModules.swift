#if os(iOS)
import SwiftUI
import TVCore

/// The Library as modules (Encounter): one entry per subscription, in the manner of the Rex module list — a rounded
/// icon, the subscription's name, a line about it and where it comes from. The corner buttons add a subscription and
/// switch between the square cards and the list; the same switch is on each module's own page for its sources.
struct LibraryModulesView: View {
    @Environment(Store.self) private var store
    @AppStorage("libraryModulesAsGrid") private var asGrid = true
    /// The viewer's own module order, one address per record, kept apart by a unit separator. It also orders the
    /// sources' answers in an aggregate search.
    @AppStorage("libraryModuleOrder") private var orderData = ""
    @State private var adding = false
    /// Modules taken out of the Library, kept reachable through the Edit menu so hiding is reversible.
    @AppStorage("libraryHiddenModules") private var hiddenData = ""
    @State private var showsHidden = false
    private var hidden: Set<String> { hiddenData.isEmpty ? [] : Set(hiddenData.components(separatedBy: "\u{1F}")) }
    private func isHidden(_ group: SourceGroup) -> Bool { hidden.contains(origin(of: group)) }

    @State private var editingOrder = false
    /// A module's own page, from the list's swipe or the square card's menu.
    @State private var detailEntry: SubscriptionEntry?
    /// A module being removed, after a confirmation.
    @State private var pendingDelete: SubscriptionEntry?
    /// The square card held for a second, whose actions hang under it.
    @State private var menuEntry: SubscriptionEntry?
    /// A card was held: the tap that ends the hold must not also open it.
    @State private var ignoresTap = false
    /// Where the held card sits, so its menu hangs off the card itself rather than the screen's bottom.
    @State private var menuAnchor: CGRect = .zero
    /// Each card's place on screen, kept up to date as the grid scrolls.
    @State private var cardFrames: [String: CGRect] = [:]
    @Environment(\.openRoute) private var openRoute

    private var savedOrder: [String] {
        orderData.isEmpty ? [] : orderData.components(separatedBy: "\u{1F}")
    }

    private var modules: [SourceGroup] {
        let all = store.sourceGroups(includeHidden: true).filter { group in
            if case .subscription = group.kind { return true }
            return false
        }
        let visible = showsHidden ? all : all.filter { !isHidden($0) }
        let order = savedOrder
        guard !order.isEmpty else { return visible }
        return visible.sorted { (order.firstIndex(of: origin(of: $0)) ?? order.count) < (order.firstIndex(of: origin(of: $1)) ?? order.count) }
    }

    private func origin(of group: SourceGroup) -> String {
        if case .subscription(let origin) = group.kind { return origin }
        return ""
    }

    private func setHidden(_ group: SourceGroup, _ on: Bool) {
        var set = hidden
        if on { set.insert(origin(of: group)) } else { set.remove(origin(of: group)) }
        hiddenData = set.sorted().joined(separator: "\u{1F}")
        if set.isEmpty { showsHidden = false }
    }

    /// The subscription behind a module, with its own page and removal.
    private func entry(for group: SourceGroup) -> SubscriptionEntry {
        store.subscriptions.first { $0.address == origin(of: group) }
            ?? SubscriptionEntry(address: origin(of: group), name: group.title)
    }

    /// The host a subscription lives on, shown under its name.
    private func place(_ address: String) -> String {
        URL(string: address)?.host().map { $0.hasPrefix("www.") ? String($0.dropFirst(4)) : $0 } ?? address
    }

    var body: some View {
        Group {
            if asGrid {
                // The grid scrolls; the list is a List of its own, which a ScrollView around it would leave empty.
                ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(modules) { group in
                        // A tap opens the module; a one-second hold opens its menu instead, and the lift that
                        // ends the hold is swallowed so the page does not open behind the menu.
                        ModuleSquare(title: group.title, subtitle: place(origin(of: group)),
                                     count: group.sites.count)
                            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .onTapGesture {
                                guard !ignoresTap else { return }
                                openRoute?(Route { AnyView(ModuleSourcesView(address: origin(of: group), title: group.title)) })
                            }
                            .background {
                                GeometryReader { proxy in
                                    Color.clear
                                        .onAppear { cardFrames[group.id] = proxy.frame(in: .global) }
                                        .onChange(of: proxy.frame(in: .global)) { _, frame in cardFrames[group.id] = frame }
                                }
                            }
                            .onLongPressGesture(minimumDuration: 1) {
                                ignoresTap = true
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                menuAnchor = cardFrames[group.id] ?? .zero
                                withAnimation(.snappy(duration: 0.2)) { menuEntry = entry(for: group) }
                                Task {
                                    try? await Task.sleep(for: .milliseconds(600))
                                    ignoresTap = false
                                }
                            }
                    }
                }
                .pageContainer()
                }
            } else {
                // A List, so a module swipes open on its own: Details on the left of the two, Delete on the right.
                List {
                    ForEach(modules) { group in
                        // Push through `openRoute` instead of a NavigationLink: the row draws its own
                        // chevron, and a link in a List would add a second, system disclosure arrow.
                        Button {
                            openRoute?(Route { AnyView(ModuleSourcesView(address: origin(of: group), title: group.title)) })
                        } label: {
                            ModuleRow(title: group.title,
                                      subtitle: L10n.text("共 %lld 个源", group.sites.count),
                                      address: origin(of: group))
                        }
                        .buttonStyle(.plain)
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button {
                                pendingDelete = entry(for: group)
                            } label: { Label(L10n.text("删除"), systemImage: "trash") }
                            .tint(.red)
                            Button {
                                detailEntry = entry(for: group)
                            } label: { Label(L10n.text("详情"), systemImage: "info.circle") }
                            .tint(.green)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .padding(.bottom, 8)
            }
        }
        .screenBackdrop()
        .screenTitle(L10n.text("Library"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        withAnimation(.snappy(duration: 0.22)) { asGrid.toggle() }
                    } label: {
                        Label(asGrid ? L10n.text("切换为列表") : L10n.text("切换为方形卡片"),
                              systemImage: asGrid ? "list.bullet" : "square.grid.2x2")
                    }
                    .accessibilityIdentifier("library.layout")
                    Button { editingOrder = true } label: {
                        Label(L10n.text("自定义排序"), systemImage: "arrow.up.arrow.down")
                    }
                    .accessibilityIdentifier("library.order")
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
                .accessibilityLabel(L10n.text("编辑"))
                .accessibilityIdentifier("library.edit")
            }
            ToolbarItem(placement: .primaryAction) {
                Button { adding = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel(L10n.text("Add Subscription"))
                    .accessibilityIdentifier("library.add")
            }
        }
        .sheet(isPresented: $adding) { AddSubscriptionSheet() }
        .sheet(isPresented: $editingOrder) {
            ModuleOrderEditor(modules: modules.map { ModuleOrderRow(id: origin(of: $0), title: $0.title) },
                              savedOrder: savedOrder) { newOrder in
                orderData = newOrder.joined(separator: "\u{1F}")
            }
        }
        .sheet(item: $detailEntry) { entry in
            NavigationStack { SubscriptionDetailView(entry: entry) }
        }
        .alert(L10n.text("删除这个模块？"), isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })) {
            Button(L10n.text("删除"), role: .destructive) {
                if let entry = pendingDelete { store.removeSubscription(entry) }
                pendingDelete = nil
            }
            Button(L10n.text("取消"), role: .cancel) { pendingDelete = nil }
        } message: {
            Text(L10n.text("它下面的源会一起移除，已保存的订阅文件也会删掉。"))
        }
        .overlay {
            if let entry = menuEntry, let group = modules.first(where: { origin(of: $0) == entry.address }) {
                // The held card is drawn again above the blur, so it stays sharp and lifts while the page around
                // it goes soft — the menu hangs off it, both standing out together.
                ModuleActionMenu(anchor: menuAnchor,
                                 detail: { menuEntry = nil; detailEntry = entry },
                                 delete: { menuEntry = nil; pendingDelete = entry },
                                 dismiss: { withAnimation(.snappy(duration: 0.2)) { menuEntry = nil } }) {
                    ModuleSquare(title: group.title, subtitle: place(origin(of: group)), count: group.sites.count)
                }
            }
        }
    }
}

/// The square card's menu: the app's glass panel, opened by holding a module for a second, with the same two
/// actions the list offers on a swipe.
private struct ModuleActionMenu<Card: View>: View {
    /// The held card's frame on screen.
    let anchor: CGRect
    let detail: () -> Void
    let delete: () -> Void
    let dismiss: () -> Void
    /// The card itself, drawn again over the blur so it stays sharp and lifts.
    @ViewBuilder var card: Card

    private let width: CGFloat = 236
    private let rowHeight: CGFloat = 54

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            let x = anchor.minX - origin.x
            let y = anchor.minY - origin.y
            ZStack(alignment: .topLeading) {
                ModuleMenuBackdrop()
                    .ignoresSafeArea()
                    .onTapGesture(perform: dismiss)
                card
                    .frame(width: anchor.width, height: anchor.height)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .black.opacity(0.35), radius: 26, y: 14)
                    .offset(x: x, y: y)
                panel
                    .offset(x: panelX(screenWidth: proxy.size.width, origin: origin),
                            y: panelY(cardY: y, screenHeight: proxy.size.height))
            }
        }
        .transition(.opacity)
    }

    private var panel: some View {
        VStack(spacing: 0) {
            row(L10n.text("详情"), symbol: "info.circle", action: detail)
            Rectangle().fill(Color.primary.opacity(0.14)).frame(height: 0.7).padding(.leading, 18)
            row(L10n.text("删除"), symbol: "trash", action: delete)
        }
        .frame(width: width)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.black.opacity(0.6))
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.6)
        }
        .shadow(color: .black.opacity(0.34), radius: 26, y: 12)
    }

    private func panelX(screenWidth: CGFloat, origin: CGPoint) -> CGFloat {
        min(max(16, anchor.minX - origin.x), max(16, screenWidth - width - 16))
    }

    private func panelY(cardY: CGFloat, screenHeight: CGFloat) -> CGFloat {
        let height = rowHeight * 2 + 1
        let above = cardY - height - 10
        if above > 8 { return above }
        return min(cardY + anchor.height + 10, screenHeight - height - 24)
    }

    private func row(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.24)) { action() }
        } label: {
            HStack(spacing: 12) {
                Text(title)
                    .font(.system(size: 17))
                    .foregroundStyle(.white)
                Spacer(minLength: 0)
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding(.horizontal, 18)
            .frame(height: rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The page behind a card's menu goes soft and dark, as the system's own menus do.
private struct ModuleMenuBackdrop: View {
    var body: some View {
        ZStack {
            VisualBlur()
            Color.black.opacity(0.32)
        }
        .contentShape(Rectangle())
    }
}

private struct VisualBlur: UIViewRepresentable {
    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
        view.isUserInteractionEnabled = false
        return view
    }
    func updateUIView(_ view: UIVisualEffectView, context: Context) {}
}

/// The square card: icon and count on the top line, name, where it lives, and how many sources.
private struct ModuleSquare: View {
    let title: String
    let subtitle: String
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Brand.onAccent)
                    .frame(width: 44, height: 44)
                    .background(Brand.accent.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Spacer(minLength: 6)
                Text("\(count)")
                    .font(.system(size: 13, weight: .semibold)).monospacedDigit()
                    .padding(.horizontal, 8).frame(height: 24)
                    .background(Color.primary.opacity(0.10), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            Spacer(minLength: 12)
            Text(title).font(.system(size: 18, weight: .semibold)).lineLimit(1)
            Text(subtitle).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1)
            Text(L10n.text("共 %lld 个源", count)).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 196, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.7)
        }
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// One module as a row: icon, name, a line under it, and the address it came from.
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


/// 自定义顺序: the modules as a reorderable list. The order is saved as the viewer drops each row, and the aggregate
/// search reads it back so a library's answers come in the order the modules are shown in.
struct ModuleOrderRow: Identifiable, Equatable {
    let id: String
    let title: String
}

struct ModuleOrderEditor: View {
    @Environment(\.dismiss) private var dismiss
    let modules: [ModuleOrderRow]
    let savedOrder: [String]
    let save: ([String]) -> Void
    @State private var rows: [ModuleOrderRow] = []

    var body: some View {
        NavigationStack {
            List {
                ForEach(rows) { row in
                    Text(row.title)
                }
                .onMove { source, destination in
                    rows.move(fromOffsets: source, toOffset: destination)
                    save(rows.map(\.id))
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(L10n.text("自定义排序"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(L10n.text("完成")) { dismiss() } }
            }
        }
        .onAppear {
            let order = savedOrder
            rows = order.isEmpty ? modules : modules.sorted { (order.firstIndex(of: $0.id) ?? order.count) < (order.firstIndex(of: $1.id) ?? order.count) }
        }
    }
}

/// One subscription's sources: the module card's page. Hide or Show Sources sits in its top-right corner, beside the
/// switch between the source grid and the source list.
struct ModuleSourcesView: View {
    @Environment(Store.self) private var store
    /// The subscription's address, as its group names it.
    let address: String
    let title: String
    @AppStorage("moduleSourcesAsGrid") private var asGrid = true
    @State private var choosingHidden = false
    @State private var ordering = false
    @State private var editingOrder = false
    /// This module's own source order, kept per subscription: the keys in the order the viewer dropped them.
    @State private var order: [String] = []

    private var originURL: URL? { URL(string: address) }
    private var sites: [Site] {
        let all = store.sourceGroups(includeHidden: false).first { group in
            if case .subscription(let other) = group.kind { return other == address }
            return false
        }?.sites ?? []
        guard !order.isEmpty else { return all }
        return all.sorted { (order.firstIndex(of: $0.key) ?? order.count) < (order.firstIndex(of: $1.key) ?? order.count) }
    }
    private var orderKey: String { "moduleSourceOrder." + address }

    /// One source as a square tile: icon over name, two to a row.
    @ViewBuilder private func tile(_ site: Site) -> some View {
        if let originURL {
            RouteLink {
                SiteView(site: site, origin: originURL, jarURL: store.subscription?.spiderURL)
            } label: {
                VStack(spacing: 10) {
                    SourceIcon(site: site, label: SourceLabel(site.name), size: 56)
                    Text(site.name)
                        .font(.system(size: 14, weight: .medium))
                        .multilineTextAlignment(.center).lineLimit(2)
                }
                .frame(maxWidth: .infinity).frame(height: 132)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.6)
                }
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder private func link(_ site: Site) -> some View {
        if let originURL {
            RouteLink {
                SiteView(site: site, origin: originURL, jarURL: store.subscription?.spiderURL)
            } label: {
                SiteCard(site: site)
            }
            .tileButton()
        }
    }

    var body: some View {
        ScrollView {
            if asGrid {
                // Two columns of square tiles: the source cards themselves are full-width rows, so a "grid" of them
                // would look exactly like the list on a phone.
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(sites) { site in tile(site) }
                }
                .pageContainer()
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(sites) { site in link(site) }
                }
                .pageContainer()
            }
        }
        .screenBackdrop()
        .screenTitle(L10n.text(title))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                // The same Edit as the Library's: the view switch and a custom order of this module's sources.
                Menu {
                    Button {
                        withAnimation(.snappy(duration: 0.22)) { asGrid.toggle() }
                    } label: {
                        Label(asGrid ? L10n.text("切换为列表") : L10n.text("切换为方形卡片"),
                              systemImage: asGrid ? "list.bullet" : "square.grid.2x2")
                    }
                    .accessibilityIdentifier("module.layout")
                    Button { editingOrder = true } label: {
                        Label(L10n.text("自定义排序"), systemImage: "arrow.up.arrow.down")
                    }
                    .accessibilityIdentifier("module.order")
                } label: {
                    Text(L10n.text("编辑"))
                }
                .accessibilityIdentifier("module.edit")
            }
            ToolbarItem(placement: .primaryAction) {
                Button { choosingHidden = true } label: { Image(systemName: "eye.slash") }
                    .accessibilityLabel(L10n.text("Hidden Sources"))
                    .accessibilityIdentifier("module.hiddenSources")
            }
        }
        .sheet(isPresented: $choosingHidden) { HiddenSourcesEditor(only: address) }
        .sheet(isPresented: $ordering) {
            if let config = store.subscription {
                SourceOrderEditor(sites: sites, automatic: store.automaticSites(config))
            }
        }
        .sheet(isPresented: $editingOrder) {
            ModuleOrderEditor(modules: sites.map { ModuleOrderRow(id: $0.key, title: $0.name) }, savedOrder: order) { keys in
                order = keys
                UserDefaults.standard.set(keys, forKey: orderKey)
            }
        }
        .onAppear { order = UserDefaults.standard.stringArray(forKey: orderKey) ?? [] }
    }
}
#endif
