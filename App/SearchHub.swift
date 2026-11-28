#if os(iOS)
import SwiftUI
import TVCore

/// The Search page, in two halves (Encounter): the media libraries (every source at once, or one of them) and TMDB
/// (titles by name, or the people in them), with a conditions sheet behind the More button.
struct SearchHubView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case library, tmdb
        var id: String { rawValue }
        var title: String { self == .library ? L10n.text("媒体库") : "TMDB" }
    }

    @State private var mode: Mode = .library

    var body: some View {
        Group {
            switch mode {
            case .library: GlobalSearchView()
            case .tmdb: TMDBSearchPage()
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) { picker }
    }

    private var picker: some View {
        HStack(spacing: 4) {
            ForEach(Mode.allCases) { option in
                let selected = mode == option
                Button {
                    withAnimation(.snappy(duration: 0.2)) { mode = option }
                } label: {
                    Text(option.title)
                        .font(.system(size: 14, weight: selected ? .semibold : .medium))
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .foregroundStyle(selected ? Brand.accent : Color.primary.opacity(0.62))
                        .background(selected ? AnyShapeStyle(Brand.accent.opacity(0.16)) : AnyShapeStyle(Color.primary.opacity(0.05)),
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(selected ? Brand.accent.opacity(0.35) : Color.primary.opacity(0.10), lineWidth: 0.7)
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.6)
        }
        .padding(.horizontal, Layout.gutter).padding(.top, 4).padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .accessibilityIdentifier("search.mode")
    }
}

/// TMDB: titles by name and people by name, filtered by the conditions sheet.
struct TMDBSearchPage: View {
    @Environment(Store.self) private var store
    @State private var model = DiscoverSearchModel()
    @State private var query = ""
    @State private var filter: TMDBCatalog.Filter?
    @State private var revision = 0
    /// Which half of TMDB is being looked at: titles (movies and series together) or the people in them.
    @State private var people = false
    @State private var showsFilters = false
    @FocusState private var focused: Bool

    private var keyword: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var hasQuery: Bool { !keyword.isEmpty || filter != nil }
    private var request: DiscoverSearchRequest { .init(keyword: keyword, feed: .popular, filter: filter, revision: revision) }
    private func group(_ kind: TMDBCatalog.SearchKind) -> DiscoverSearchGroup? { model.groups[kind] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // The type chips belong to the page itself, shown before a search; only the results wait for one.
                chips
                if hasQuery { results }
            }
            .pageContainer()
        }
        .scrollDismissesKeyboard(.interactively)
        .screenBackdrop()
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: L10n.text("搜索电影和剧集"))
        .onSubmit(of: .search) { revision += 1 }
        .onChange(of: query) { _, new in if new.isEmpty { revision += 1 } }
        .task(id: request) {
            // Nothing loads before a search: the feed alone kept the page busy and the chips in the way.
            guard hasQuery else { model.groups = [:]; return }
            await model.load(request)
        }
        .sheet(isPresented: $showsFilters) {
            ConditionsSearchSheet(filter: $filter) { revision += 1 }
        }
    }

    private var chips: some View {
        HStack(spacing: 8) {
            chip(L10n.text("电影和剧集"), symbol: "film", selected: !people) { people = false }
            chip(L10n.text("演职人员"), symbol: "person.2", selected: people) { people = true }
            Spacer(minLength: 0)
            Button { showsFilters = true } label: {
                HStack(spacing: 5) {
                    Image(systemName: "slider.horizontal.3")
                    Text(L10n.text("更多"))
                }
                .font(.system(size: 13, weight: .medium))
                .padding(.horizontal, 12).frame(height: 34)
                .foregroundStyle(Brand.accent)
                .background(Brand.accent.opacity(0.14), in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("search.more")
        }
    }

    private func chip(_ title: String, symbol: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                Text(title)
            }
            .font(.system(size: 13, weight: selected ? .semibold : .medium))
            .padding(.horizontal, 12).frame(height: 34)
            .foregroundStyle(selected ? Color.primary : Color.secondary)
            .background(selected ? AnyShapeStyle(.thinMaterial) : AnyShapeStyle(Color.primary.opacity(0.06)),
                        in: Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var results: some View {
        if model.loading && model.groups.isEmpty {
            ProgressView().frame(maxWidth: .infinity).padding(.top, 60)
        } else if model.failed && model.groups.isEmpty {
            EmptyResults(symbol: "wifi.exclamationmark", title: L10n.text("Couldn't Load Results"), action: L10n.text("Try Again")) { revision += 1 }
        } else if people {
            let persons = (group(.person)?.people ?? [])
            if persons.isEmpty { empty }
            else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 14) {
                    ForEach(persons) { person in
                        // On the stack's path, so a page this one opens (a person's titles) comes up over it rather
                        // than underneath, where Back was needed to see it.
                        RouteLink { DiscoverPersonView(id: person.id, name: person.name, profile: person.profile) } label: { personTile(person) }
                            .buttonStyle(.plain)
                    }
                }
            }
        } else {
            let movies = group(.movie)?.items ?? []
            let series = group(.tv)?.items ?? []
            if movies.isEmpty && series.isEmpty { empty }
            else {
                if !movies.isEmpty {
                    sectionTitle(L10n.text("电影"))
                    ForEach(movies, id: \.key) { item in row(item) }
                }
                if !series.isEmpty {
                    sectionTitle(L10n.text("剧集"))
                    ForEach(series, id: \.key) { item in row(item) }
                }
            }
        }
    }

    private var empty: some View {
        EmptyResults(symbol: "magnifyingglass", title: L10n.text("No Results"),
                     message: L10n.text("Try another title or change your filters."))
            .padding(.top, 30)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.system(size: 16, weight: .semibold)).padding(.top, 4)
    }

    private func row(_ item: TMDBCatalog.Item) -> some View {
        RouteLink { DiscoverDetailView(item: item) } label: { DiscoverSearchRow(item: item) }
            .buttonStyle(.plain)
    }

    private func personTile(_ person: TMDBCatalog.SearchPerson) -> some View {
        VStack(spacing: 0) {
            PosterImage(url: person.profile, symbol: "person.fill")
                .frame(width: 76, height: 76).clipShape(Circle())
            Text(person.name).font(.system(size: 13)).lineLimit(1).padding(.top, 6)
            Text(L10n.text(person.department == "Acting" ? "Actor" : person.department ?? "People"))
                .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

/// 条件搜索: the conditions in one sheet, as the reference app has them — content type, sort, genres, years, region
/// and language — then Search applies them.
struct ConditionsSearchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Binding var filter: TMDBCatalog.Filter?
    let apply: () -> Void
    @State private var draft = TMDBCatalog.Filter()

    private let sections: [DiscoverFilterSection] = [.type, .sort, .genres, .years, .region, .language]

    private var panel: Color {
        scheme == .dark ? Color(red: 0.20, green: 0.19, blue: 0.24) : Color(red: 0.95, green: 0.94, blue: 0.98)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(sections, id: \.self) { section in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(section.title).font(.footnote).foregroundStyle(.secondary)
                            // The panel's own buttons are glass on glass: on this sheet's plain page they read as bare
                            // words, so each section sits on a tinted card that makes every chip a visible button.
                            DiscoverSearchFilters(filter: $draft, section: section)
                                .padding(12)
                                .background(panel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.7)
                                }
                        }
                    }
                }
                .padding(16)
            }
            .scrollContentBackground(.hidden)
            .background { Backdrop() }
            .navigationTitle(L10n.text("条件搜索"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L10n.text("取消")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("搜索")) {
                        if draft.isValid { filter = draft } else { filter = nil }
                        apply(); dismiss()
                    }.fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.large])
        .onAppear { draft = filter ?? .init() }
    }
}
#endif
