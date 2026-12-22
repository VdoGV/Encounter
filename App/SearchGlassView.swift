import SwiftUI
import TVCore

/// The 搜索 tab: the light frosted hero style of the reference, with the search, scope, category, filter-chip and
/// 条件搜索 behaviour of the recording.
struct SearchGlassView: View {
    @State private var query = ""
    @State private var scope = 0            // 影视 / 人物
    @State private var kind = "全部"          // 全部 电影 剧集 动漫 综艺
    @State private var minScore = false
    @State private var unwatched = false
    @State private var favorited = false
    @State private var conditionShown = false
    @State private var conditions = SearchConditions()
    @FocusState private var focused: Bool

    private let kinds = ["全部", "电影", "剧集", "动漫", "综艺"]

    var body: some View {
        ZStack(alignment: .top) {
            backdrop
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    searchField
                        .padding(.horizontal, 18).padding(.top, 24)
                    scopeRow
                        .padding(.horizontal, 20).padding(.top, 16)
                    kindRow
                        .padding(.horizontal, 20).padding(.top, 20)
                    chipRow
                        .padding(.horizontal, 20).padding(.top, 16)
                    results
                        .padding(.top, 22)
                    Spacer(minLength: 130)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollIndicators(.hidden)
        }
        .background(Color(red: 0.93, green: 0.94, blue: 0.95).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .sheet(isPresented: $conditionShown) {
            SearchConditionSheet(conditions: $conditions) { conditionShown = false }
        }
    }

    private var backdrop: some View {
        LinearGradient(colors: [Color(red: 0.42, green: 0.50, blue: 0.70), Color(red: 0.68, green: 0.74, blue: 0.84), Color(red: 0.93, green: 0.94, blue: 0.95)],
                       startPoint: .top, endPoint: .bottom)
            .frame(height: 620)
            .overlay(alignment: .topTrailing) {
                RadialGradient(colors: [Color(red: 0.95, green: 0.82, blue: 0.62).opacity(0.55), .clear], center: .topTrailing, startRadius: 10, endRadius: 340)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                HStack(spacing: 2) {
                    Text("搜索").font(.system(size: 46, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
                    Image(systemName: "sparkle").font(.system(size: 20, weight: .bold)).foregroundStyle(Color(red: 0.05, green: 0.82, blue: 0.62)).offset(y: 8)
                }
                Spacer()
                Button { conditionShown = true } label: {
                    Image(systemName: "slider.horizontal.3").font(.system(size: 20, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 44, height: 44).background(Color.black.opacity(0.42), in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.16), lineWidth: 1))
                }.buttonStyle(.plain).accessibilityLabel("条件搜索")
            }
            Text("搜索资源库中的影片与剧集").font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.85))
        }
        .padding(.horizontal, 22).padding(.top, 66)
    }

    private var searchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass").font(.system(size: 20, weight: .semibold)).foregroundStyle(.primary.opacity(0.7))
            TextField("片名、剧集或单集", text: $query)
                .font(.system(size: 18, weight: .medium)).focused($focused)
                .submitLabel(.search)
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 20).frame(height: 54)
        .background(.white.opacity(0.9), in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.6), lineWidth: 1))
        .shadow(color: .black.opacity(0.06), radius: 10, y: 3)
    }

    private var scopeRow: some View {
        HStack(spacing: 10) {
            ForEach(["影视", "人物"].indices, id: \.self) { index in
                Button { withAnimation(.easeInOut(duration: 0.2)) { scope = index } } label: {
                    Text(["影视", "人物"][index]).font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(scope == index ? .white : .primary.opacity(0.8))
                        .padding(.horizontal, 18).frame(height: 38)
                        .background(scope == index ? Color(red: 0.07, green: 0.44, blue: 0.31) : Color.clear, in: Capsule())
                }.buttonStyle(.plain)
            }
            Spacer()
            Menu {
                Button("全部服务器") {}
            } label: {
                Text("全部服务器").font(.system(size: 15, weight: .medium)).foregroundStyle(.primary.opacity(0.85))
            }
        }
    }

    private var kindRow: some View {
        HStack(spacing: 26) {
            ForEach(kinds, id: \.self) { item in
                Button { withAnimation(.easeInOut(duration: 0.2)) { kind = item } } label: {
                    VStack(spacing: 7) {
                        Text(item).font(.system(size: 18, weight: kind == item ? .bold : .medium))
                            .foregroundStyle(kind == item ? .primary : .secondary)
                        Rectangle().fill(kind == item ? Color(red: 0.09, green: 0.55, blue: 0.38) : .clear).frame(height: 2.5).frame(width: 34)
                    }
                }.buttonStyle(.plain)
            }
            Spacer()
        }
    }

    private var chipRow: some View {
        HStack(spacing: 10) {
            filterChip("star.fill", "评分 8+", on: $minScore)
            filterChip("eye", "未看过", on: $unwatched)
            filterChip("heart", "已收藏", on: $favorited)
            Spacer()
        }
    }

    private func filterChip(_ symbol: String, _ title: String, on: Binding<Bool>) -> some View {
        Button { withAnimation(.snappy(duration: 0.2)) { on.wrappedValue.toggle() } } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(on.wrappedValue ? Color(red: 0.07, green: 0.44, blue: 0.31) : .secondary)
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(.primary.opacity(0.9))
            }
            .padding(.horizontal, 14).frame(height: 38)
            .background(on.wrappedValue ? Color(red: 0.07, green: 0.44, blue: 0.31).opacity(0.14) : Color.white.opacity(0.55), in: Capsule())
        }.buttonStyle(.plain)
    }

    private var results: some View {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let found = trimmed.isEmpty ? [] : SearchSamples.items.filter { item in
            (kind == "全部" || item.kind == kind)
                && (!minScore || item.score >= 8)
                && (!favorited || item.favorited)
                && (!unwatched || !item.watched)
                && (item.title.localizedCaseInsensitiveContains(trimmed) || item.alias.localizedCaseInsensitiveContains(trimmed))
        }
        return Group {
            if trimmed.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "magnifyingglass").font(.system(size: 40, weight: .medium)).foregroundStyle(.primary.opacity(0.35))
                    Text("搜索订阅中所有可用的视频源").font(.system(size: 16, weight: .semibold)).foregroundStyle(.primary.opacity(0.75))
                }.frame(maxWidth: .infinity).padding(.top, 90)
            } else if found.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "magnifyingglass").font(.system(size: 40, weight: .medium)).foregroundStyle(.primary.opacity(0.35))
                    Text("没有找到“\(trimmed)”").font(.system(size: 17, weight: .semibold))
                    Text("换个关键词，或减少筛选条件试试。").font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity).padding(.top, 90)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text("找到 \(found.count) 个结果").font(.system(size: 15, weight: .semibold)).foregroundStyle(.secondary).padding(.horizontal, 20)
                    ForEach(found) { item in SearchResultCard(item: item) }
                }.padding(.horizontal, 18)
            }
        }
    }
}

// MARK: - Model

struct SearchConditions: Equatable {
    var category = "电影"
    var sort = "热度从高到低"
    var minRating = "不限"
    var minVotes = "不限"
    var year = "不限"
    var region = "不限"
    var genre: Set<String> = []
    var language = "不限"
    var minRuntime = ""
    var maxRuntime = ""
}

private struct SearchSample: Identifiable {
    let id = UUID()
    let title: String
    let alias: String
    let kind: String
    let year: String
    let score: Double
    let source: String
    let watched: Bool
    let favorited: Bool
    let colors: [Color]
}

private enum SearchSamples {
    static let items: [SearchSample] = [
        .init(title: "陷阱", alias: "Trap", kind: "电影", year: "2015", score: 8.3, source: "予初（公益服）", watched: true, favorited: true, colors: [Color(red: 0.35, green: 0.30, blue: 0.24), Color(red: 0.16, green: 0.15, blue: 0.14)]),
        .init(title: "恋之罪", alias: "Guilty of Romance", kind: "电影", year: "2011", score: 8.1, source: "予初（公益服）", watched: false, favorited: false, colors: [Color(red: 0.80, green: 0.12, blue: 0.45), Color(red: 0.24, green: 0.40, blue: 0.36)]),
        .init(title: "醒来变成吸血鬼", alias: "Wake Up a Vampire", kind: "剧集", year: "2023", score: 7.2, source: "予初（公益服）", watched: false, favorited: true, colors: [Color(red: 0.95, green: 0.45, blue: 0.20), Color(red: 0.30, green: 0.18, blue: 0.35)]),
        .init(title: "上流社会", alias: "High Society", kind: "电影", year: "2024", score: 7.6, source: "ChaPanda", watched: true, favorited: false, colors: [Color(red: 0.28, green: 0.30, blue: 0.40), Color(red: 0.10, green: 0.12, blue: 0.16)]),
        .init(title: "名侦探柯南", alias: "Detective Conan", kind: "动漫", year: "1996", score: 9.2, source: "予初（公益服）", watched: false, favorited: true, colors: [Color(red: 0.25, green: 0.45, blue: 0.85), Color(red: 0.10, green: 0.18, blue: 0.40)]),
        .init(title: "蛇舌", alias: "Snakeskin", kind: "电影", year: "2008", score: 7.9, source: "予初（公益服）", watched: false, favorited: false, colors: [Color(red: 0.45, green: 0.20, blue: 0.22), Color(red: 0.14, green: 0.10, blue: 0.12)]),
        .init(title: "奔跑吧", alias: "Keep Running", kind: "综艺", year: "2014", score: 6.8, source: "ChaPanda", watched: true, favorited: false, colors: [Color(red: 0.20, green: 0.60, blue: 0.75), Color(red: 0.10, green: 0.25, blue: 0.40)]),
    ]
}

private struct SearchResultCard: View {
    let item: SearchSample
    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(LinearGradient(colors: item.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 78, height: 108)
            VStack(alignment: .leading, spacing: 6) {
                Text(item.title).font(.system(size: 19, weight: .bold)).lineLimit(1)
                Text("\(item.alias) · \(item.year) · \(item.kind)").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary).lineLimit(1)
                HStack(spacing: 5) {
                    Image(systemName: "star.fill").font(.system(size: 11)).foregroundStyle(.orange)
                    Text(String(format: "%.1f", item.score)).font(.system(size: 13, weight: .semibold))
                    Text("· \(item.source)").font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary).lineLimit(1)
                }
                HStack(spacing: 6) {
                    if item.watched { tag("看过") }
                    if item.favorited { tag("已收藏") }
                }
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(.secondary)
        }
        .padding(12)
        .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
    }

    private func tag(_ text: String) -> some View {
        Text(text).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color(red: 0.07, green: 0.44, blue: 0.31))
            .padding(.horizontal, 8).frame(height: 22).background(Color(red: 0.07, green: 0.44, blue: 0.31).opacity(0.12), in: Capsule())
    }
}

// MARK: - 条件搜索

private struct SearchConditionSheet: View {
    @Binding var conditions: SearchConditions
    var apply: () -> Void

    private let sorts = ["热度从高到低", "热度从低到高", "评分从高到低", "评分从低到高", "最新优先", "最早优先", "评价人数最多", "票房最高"]
    private let ratings = ["不限", "6+", "7+", "8+", "9+"]
    private let votes = ["不限", "100+", "500+", "1000+", "5000+"]
    private let years = ["不限", "2026", "2025", "2024", "2023", "2022", "2020年代", "2010年代", "2000年代", "1990年代", "1980年代", "1970年代", "1960年代", "1950年代", "1940年代", "1930年代", "1920年代", "1910年代", "1900年代"]
    private let regions = ["不限", "中国大陆", "香港", "台湾", "美国", "英国", "日本", "韩国", "法国", "德国", "印度", "泰国"]
    private let genres = ["动作", "冒险", "动画", "喜剧", "犯罪", "纪录", "剧情", "家庭", "奇幻", "历史", "恐怖", "音乐", "悬疑", "爱情", "科幻", "电视电影", "惊悚", "战争", "西部"]
    private let languages = ["不限", "中文", "英语", "日语", "韩语"]

    var body: some View {
        ZStack(alignment: .top) {
            Color(red: 0.10, green: 0.10, blue: 0.14).ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button("取消") { apply() }.font(.system(size: 17, weight: .medium)).foregroundStyle(Color(red: 0.95, green: 0.78, blue: 0.35))
                    Spacer()
                    Text("条件搜索").font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                    Spacer()
                    Button("搜索") { apply() }.font(.system(size: 17, weight: .semibold)).foregroundStyle(Color(red: 0.95, green: 0.78, blue: 0.35))
                }.padding(.horizontal, 18).frame(height: 54)
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        group("影视类别") {
                            chip("电影", selected: conditions.category == "电影") { conditions.category = "电影" }
                            chip("电视剧", selected: conditions.category == "电视剧") { conditions.category = "电视剧" }
                        }
                        group("排序") {
                            ForEach(sorts, id: \.self) { value in
                                chip(value, selected: conditions.sort == value) { conditions.sort = value }
                            }
                        }
                        group("最低评分") {
                            ForEach(ratings, id: \.self) { value in
                                chip(value, selected: conditions.minRating == value) { conditions.minRating = value }
                            }
                        }
                        group("最低评价人数") {
                            ForEach(votes, id: \.self) { value in
                                chip(value, selected: conditions.minVotes == value) { conditions.minVotes = value }
                            }
                        }
                        group("时长（分钟）") {
                            TextField("起始", text: $conditions.minRuntime)
                                .keyboardType(.numberPad).padding(.horizontal, 12).frame(width: 110, height: 40)
                                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                            Text("—").foregroundStyle(.secondary)
                            TextField("截止", text: $conditions.maxRuntime)
                                .keyboardType(.numberPad).padding(.horizontal, 12).frame(width: 110, height: 40)
                                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                        }
                        group("年份") {
                            ForEach(years, id: \.self) { value in
                                chip(value, selected: conditions.year == value) { conditions.year = value }
                            }
                        }
                        group("地区") {
                            ForEach(regions, id: \.self) { value in
                                chip(value, selected: conditions.region == value) { conditions.region = value }
                            }
                        }
                        group("题材") {
                            ForEach(genres, id: \.self) { value in
                                chip(value, selected: conditions.genre.contains(value)) {
                                    if conditions.genre.contains(value) { conditions.genre.remove(value) } else { conditions.genre.insert(value) }
                                }
                            }
                        }
                        group("语言") {
                            ForEach(languages, id: \.self) { value in
                                chip(value, selected: conditions.language == value) { conditions.language = value }
                            }
                        }
                        HStack(spacing: 12) {
                            Button { conditions = SearchConditions() } label: {
                                Text("重置").font(.system(size: 17, weight: .semibold)).frame(maxWidth: .infinity).frame(height: 48)
                                    .background(Color.white.opacity(0.12), in: Capsule())
                            }.buttonStyle(.plain)
                            Button { apply() } label: {
                                Text("应用").font(.system(size: 17, weight: .bold)).foregroundStyle(.black).frame(maxWidth: .infinity).frame(height: 48)
                                    .background(Color(red: 0.95, green: 0.78, blue: 0.35), in: Capsule())
                            }.buttonStyle(.plain)
                        }.padding(.top, 10)
                    }
                    .padding(.horizontal, 18).padding(.vertical, 16)
                    .background(Color(red: 0.19, green: 0.16, blue: 0.26), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .padding(.horizontal, 16).padding(.bottom, 30)
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDragIndicator(.visible)
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
            SearchChipFlow(spacing: 8) { content() }
        }
    }

    private func chip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy(duration: 0.15)) { action() } } label: {
            Text(title).font(.system(size: 14, weight: .semibold))
                .foregroundStyle(selected ? Color.black : Color.white.opacity(0.9))
                .padding(.horizontal, 14).frame(height: 36)
                .background(selected ? Color.white : Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }.buttonStyle(.plain)
    }
}

/// Simple wrapping flow layout for the condition chips.
struct SearchChipFlow: SwiftUI.Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: width, height: y + rowHeight)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}