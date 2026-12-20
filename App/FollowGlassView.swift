import SwiftUI
import TVCore

/// 追剧 page (the Watch/Follow tab): hero header with calendar, history and reminder buttons, a four-way segmented
/// control (续播 / 订阅 / 待看 / 收藏) and the content under it, plus its secondary pages.
struct FollowGlassView: View {
    var body: some View {
        NavigationStack {
            FollowHomeContent()
                .navigationDestination(for: FollowRoute.self) { route in
                    switch route {
                    case .privateLists: PrivateListsGlassView()
                    case .calendar: FollowCalendarGlassView()
                    case .history: PlayHistoryGlassView()
                    }
                }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

enum FollowRoute: Hashable { case privateLists, calendar, history }

private enum FollowTab: String, CaseIterable, Identifiable {
    case resume = "续播", subscribed = "订阅", watchlist = "待看", favorites = "收藏"
    var id: String { rawValue }
}

private struct FollowItem: Identifiable {
    let id = UUID()
    let source: String
    let title: String
    let year: String
    let progressText: String
    let fraction: Double
    let colors: [Color]
    let clock: String
}

private let followSamples: [FollowItem] = [
    .init(source: "予初（公益服）", title: "陷阱", year: "2015", progressText: "1:05:22  / 1:36:00", fraction: 0.68, colors: [Color(red: 0.35, green: 0.30, blue: 0.24), Color(red: 0.16, green: 0.15, blue: 0.14)], clock: "11:38"),
    .init(source: "予初（公益服）", title: "恋之罪", year: "2011", progressText: "00:16  / 1:54:00", fraction: 0.02, colors: [Color(red: 0.80, green: 0.12, blue: 0.45), Color(red: 0.24, green: 0.40, blue: 0.36)], clock: "11:14"),
    .init(source: "予初（公益服）", title: "上流社会", year: "2024", progressText: "12:40  / 1:28:00", fraction: 0.15, colors: [Color(red: 0.28, green: 0.30, blue: 0.40), Color(red: 0.10, green: 0.12, blue: 0.16)], clock: "10:52"),
]

private struct FollowHomeContent: View {
    @Environment(Store.self) private var store
    @State private var tab: FollowTab = .resume
    @State private var reminders = false
    @State private var showReminders = false
    @State private var editing = false
    @State private var cardLayout = "磨砂横幅"
    private static let cardLayouts = ["紧凑卡片", "封面网格", "磨砂横幅"]
    @State private var scrolling: CGFloat = 0

    var body: some View {
        ZStack(alignment: .top) {
            heroBackdrop
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    segmented
                        .padding(.horizontal, 18).padding(.top, 22)
                    actionRow
                        .padding(.horizontal, 22).padding(.top, 20)
                    switch tab {
                    case .resume: resumeSection
                    case .subscribed: subscribedSection
                    case .watchlist: watchlistSection
                    case .favorites: favoritesSection
                    }
                    Spacer(minLength: 130)
                }
            }
            .scrollIndicators(.hidden)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, value in scrolling = max(value, 0) }
        }
        .background(Color(red: 0.93, green: 0.94, blue: 0.93).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .sheet(isPresented: $showReminders) { NewEpisodeReminderSheet() }
    }

    private var heroBackdrop: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.18, green: 0.20, blue: 0.14), Color(red: 0.34, green: 0.32, blue: 0.22), Color(red: 0.62, green: 0.62, blue: 0.55), Color(red: 0.93, green: 0.94, blue: 0.93)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color(red: 0.75, green: 0.62, blue: 0.40).opacity(0.55), .clear], center: .topTrailing, startRadius: 20, endRadius: 360)
            LinearGradient(colors: [.clear, Color(red: 0.93, green: 0.94, blue: 0.93).opacity(0.95)], startPoint: .center, endPoint: .bottom).frame(height: 300).offset(y: 300)
        }
        .frame(height: 640)
        .offset(y: -scrolling * 0.35)
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                HStack(spacing: 2) {
                    Text("追剧").font(.system(size: 46, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.3), radius: 6, y: 2)
                    Image(systemName: "sparkle").font(.system(size: 20, weight: .bold)).foregroundStyle(Color(red: 0.05, green: 0.82, blue: 0.62)).offset(y: 10)
                }
                Spacer()
                NavigationLink(value: FollowRoute.calendar) { circleIcon("calendar") }
                    .buttonStyle(.plain).accessibilityLabel("追剧日历")
                NavigationLink(value: FollowRoute.history) { circleIcon("clock") }
                    .buttonStyle(.plain).accessibilityLabel("播放记录")
                Menu {
                    ForEach(Self.cardLayouts, id: \.self) { option in
                        Button { withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) { cardLayout = option } } label: {
                            if cardLayout == option { Label(option, systemImage: "checkmark") } else { Text(option) }
                        }
                    }
                } label: { circleIcon("line.3.horizontal") }
                    .accessibilityLabel("卡片布局")
            }
            Text("续播、订阅、待看与收藏").font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.82))
        }
        .padding(.horizontal, 22)
        .padding(.top, 66)
    }

    private func circleIcon(_ symbol: String) -> some View {
        Image(systemName: symbol).font(.system(size: 19, weight: .semibold)).foregroundStyle(.white)
            .frame(width: 44, height: 44).background(Color.black.opacity(0.42), in: Circle())
            .overlay(Circle().stroke(.white.opacity(0.16), lineWidth: 1))
    }

    private var segmented: some View {
        HStack(spacing: 0) {
            ForEach(FollowTab.allCases) { item in
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) { tab = item }
                } label: {
                    Text(item.rawValue).font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(tab == item ? Color.white : Color.primary.opacity(0.85))
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .background {
                            if tab == item {
                                Capsule().fill(Color(red: 0.07, green: 0.44, blue: 0.31))
                                    .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
                            }
                        }
                        .contentShape(.rect)
                }.buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(Color.white.opacity(0.88), in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.5), lineWidth: 1))
    }

    private var actionRow: some View {
        HStack(spacing: 12) {
            Button {} label: { Text("编辑").font(.system(size: 15, weight: .medium)).foregroundStyle(.primary.opacity(0.65)) }
                .buttonStyle(.plain)
            Spacer()
            if tab == .watchlist {
                Menu {
                    Button("Noctra") {}
                } label: {
                    HStack(spacing: 5) {
                        Text("Noctra").font(.system(size: 15, weight: .semibold))
                        Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold))
                    }.foregroundStyle(.primary).padding(.horizontal, 16).frame(height: 40)
                    .background(Color.white.opacity(0.92), in: Capsule())
                }
            }
            NavigationLink(value: FollowRoute.privateLists) {
                HStack(spacing: 6) {
                    Image(systemName: "folder.fill").font(.system(size: 13, weight: .semibold))
                    Text("私人影单").font(.system(size: 15, weight: .semibold))
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold))
                }.foregroundStyle(.primary).padding(.horizontal, 16).frame(height: 40)
                .background(Color.white.opacity(0.92), in: Capsule())
            }.buttonStyle(.plain)
        }
    }

    // MARK: 续播

    private var resumeSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("今天").font(.system(size: 30, weight: .bold))
                Spacer()
                Text("\(followSamples.count) 条").font(.system(size: 15, weight: .medium)).foregroundStyle(.secondary)
            }
            Text("2026年12月21日 星期一").font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary).padding(.top, 4)
            Group {
                switch cardLayout {
                case "紧凑卡片":
                    VStack(spacing: 10) {
                        ForEach(followSamples) { item in FollowCompactRow(item: item) }
                    }
                case "封面网格":
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(followSamples) { item in FollowPosterCard(item: item) }
                    }
                default:
                    VStack(spacing: 14) {
                        ForEach(followSamples) { item in FollowResumeCard(item: item) }
                    }
                }
            }.padding(.top, 16)
        }
        .padding(.horizontal, 18).padding(.top, 8)
    }

    // MARK: 订阅

    private var subscribedSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("更新提醒").font(.system(size: 19, weight: .semibold))
                Spacer()
                Toggle("", isOn: $reminders).labelsHidden().tint(Color(red: 0.07, green: 0.44, blue: 0.31)).scaleEffect(1.05)
                Button {} label: { Image(systemName: "arrow.clockwise").font(.system(size: 18, weight: .semibold)).foregroundStyle(.primary) }
                    .buttonStyle(.plain).padding(.leading, 14)
            }
            Text("剧集与动漫检查新集，电影检查资源入库；前台每 15 分钟检查。")
                .font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary).padding(.top, 10)
            GlassEmptyState(symbol: "bell", title: "还没有订阅", message: "在剧集详情中添加订阅。")
                .padding(.top, 90)
        }
        .padding(.horizontal, 22).padding(.top, 6)
    }

    // MARK: 待看

    private var watchlistSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("数据来源").font(.system(size: 15, weight: .medium)).foregroundStyle(.primary.opacity(0.6))
            GlassEmptyState(symbol: "play.rectangle", title: "还没有待看的影片", message: "在影片详情中添加待看。")
                .padding(.top, 80)
        }
        .padding(.horizontal, 22).padding(.top, 10)
    }

    // MARK: 收藏

    private var favoritesSection: some View {
        VStack(spacing: 0) {
            GlassEmptyState(symbol: "bookmark", title: "还没有收藏", message: "在影片详情中添加收藏。")
                .padding(.top, 90)
        }.frame(maxWidth: .infinity)
    }
}

private struct FollowCompactRow: View {
    let item: FollowItem
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(LinearGradient(colors: item.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 96, height: 60)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title).font(.system(size: 17, weight: .bold)).lineLimit(1)
                Text("\(item.year) · \(item.source)").font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary).lineLimit(1)
                Capsule().fill(.black.opacity(0.12)).frame(height: 3).overlay(alignment: .leading) { Capsule().fill(Color(red: 0.07, green: 0.44, blue: 0.31)).frame(width: 80 * item.fraction) }
            }
            Spacer()
            Image(systemName: "play.fill").font(.system(size: 14, weight: .bold)).foregroundStyle(.primary)
        }
        .padding(12)
        .background(Color.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
    }
}

private struct FollowPosterCard: View {
    let item: FollowItem
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(LinearGradient(colors: item.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 220)
            LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title).font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                Text(item.year).font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.8))
            }.padding(14)
        }
        .frame(height: 220)
    }
}

private struct FollowResumeCard: View {
    let item: FollowItem
    var showsClock = false
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: item.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 248)
            LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(item.source).font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    if showsClock { Text(item.clock).font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.9)) }
                }
                Spacer()
                Text(item.title).font(.system(size: 28, weight: .bold)).foregroundStyle(.white)
                Text(item.year).font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.8)).padding(.top, 3)
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(item.progressText).font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.9)).monospacedDigit()
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.28))
                                Capsule().fill(.white).frame(width: proxy.size.width * item.fraction)
                            }
                        }.frame(height: 4).frame(width: 220)
                    }
                    Spacer()
                    Button {} label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill").font(.system(size: 11, weight: .bold))
                            Text("继续").font(.system(size: 15, weight: .semibold))
                        }.foregroundStyle(.white).padding(.horizontal, 16).frame(height: 40)
                        .background(Color.black.opacity(0.42), in: Capsule())
                    }.buttonStyle(.plain)
                }.padding(.top, 12)
            }
            .padding(18)
        }
        .frame(height: 248)
    }
}

private struct GlassEmptyState: View {
    let symbol: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 38, weight: .medium)).foregroundStyle(.primary.opacity(0.55))
            Text(title).font(.system(size: 22, weight: .bold))
            Text(message).font(.system(size: 15, weight: .medium)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 私人影单

private struct PrivateListsGlassView: View {
    @State private var lists: [String] = []
    @State private var naming = false
    @State private var newName = ""

    var body: some View {
        ZStack(alignment: .top) {
            FollowWarmBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .center, spacing: 14) {
                        BackCircle()
                        HStack(spacing: 2) {
                            Text("私人影单").font(.system(size: 38, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                            Image(systemName: "sparkle").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(red: 0.05, green: 0.82, blue: 0.62)).offset(y: 8)
                        }.lineLimit(1).minimumScaleFactor(0.7)
                        Spacer()
                        Button { startNaming() } label: {
                            Image(systemName: "plus").font(.system(size: 22, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 44, height: 44).background(Color.black.opacity(0.45), in: Circle())
                        }.buttonStyle(.plain)
                    }.padding(.horizontal, 16).padding(.top, 66)
                    Text("创建和管理私人影单").font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.85)).padding(.horizontal, 22).padding(.top, 8)

                    if lists.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "folder.fill").font(.system(size: 36, weight: .medium)).foregroundStyle(.primary.opacity(0.5))
                            Text("还没有影单").font(.system(size: 23, weight: .bold))
                            Button { startNaming() } label: {
                                Text("新建影单").font(.system(size: 16, weight: .semibold)).foregroundStyle(.primary)
                                    .padding(.horizontal, 18).frame(height: 38).background(Color.black.opacity(0.08), in: Capsule())
                            }.buttonStyle(.plain)
                        }.frame(maxWidth: .infinity).padding(.top, 110)
                    } else {
                        VStack(spacing: 10) {
                            ForEach(lists, id: \.self) { name in
                                HStack(spacing: 12) {
                                    Image(systemName: "folder.fill").font(.system(size: 20)).foregroundStyle(Color(red: 0.20, green: 0.55, blue: 1.0))
                                    Text(name).font(.system(size: 18, weight: .semibold))
                                    Spacer()
                                    Text("0").font(.system(size: 15, weight: .medium)).foregroundStyle(.secondary)
                                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 18).frame(height: 66)
                                .background(Color.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            }
                        }.padding(.horizontal, 18).padding(.top, 30)
                    }
                    Spacer(minLength: 80)
                }
            }
        }
        .background(Color(red: 0.94, green: 0.94, blue: 0.92).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
        .alert("新建影单", isPresented: $naming) {
            TextField("影单名称", text: $newName)
            Button("取消", role: .cancel) { newName = "" }
            Button("创建") { if !newName.isEmpty { lists.append(newName); newName = "" } }
        }
    }

    private func startNaming() { newName = ""; naming = true }
}

private struct BackCircle: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Button { dismiss() } label: {
            Image(systemName: "chevron.left").font(.system(size: 22, weight: .bold)).foregroundStyle(.white)
                .frame(width: 44, height: 44).background(Color.black.opacity(0.42), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.16), lineWidth: 1))
        }.buttonStyle(.plain)
    }
}

private struct FollowWarmBackdrop: View {
    var body: some View {
        LinearGradient(colors: [Color(red: 0.30, green: 0.20, blue: 0.14), Color(red: 0.62, green: 0.48, blue: 0.36), Color(red: 0.94, green: 0.94, blue: 0.92)],
                       startPoint: .top, endPoint: .bottom)
            .frame(height: 560)
            .overlay(alignment: .topTrailing) { RadialGradient(colors: [Color(red: 0.95, green: 0.75, blue: 0.45).opacity(0.5), .clear], center: .topTrailing, startRadius: 10, endRadius: 300) }
            .ignoresSafeArea()
    }
}

// MARK: - 追剧日历

private struct FollowCalendarGlassView: View {
    @State private var mode = 0
    @State private var selectedDay = 21
    @State private var showReminders = false
    private let weekdays = ["日", "一", "二", "三", "四", "五", "六"]

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.34, green: 0.36, blue: 0.66), Color(red: 0.55, green: 0.52, blue: 0.78), Color(red: 0.93, green: 0.93, blue: 0.96)],
                           startPoint: .top, endPoint: .bottom).frame(height: 620).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 12) {
                        BackCircle()
                        Spacer()
                        Button { showReminders = true } label: {
                            Image(systemName: "bell").font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                                .frame(width: 44, height: 44).background(Color.black.opacity(0.32), in: Circle())
                        }.buttonStyle(.plain).accessibilityLabel("新集提醒")
                    }.padding(.horizontal, 16).padding(.top, 66)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 2) {
                            Text("追剧日历").font(.system(size: 38, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                            Image(systemName: "sparkle").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(red: 0.05, green: 0.82, blue: 0.62)).offset(y: 8)
                        }
                        Text("查看播出计划与新集提醒").font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.82))
                    }.padding(.horizontal, 22).padding(.top, -6)

                    HStack(spacing: 0) {
                        ForEach(["播出计划", "观影记录"].indices, id: \.self) { index in
                            Button { withAnimation(.easeInOut(duration: 0.2)) { mode = index } } label: {
                                Text(["播出计划", "观影记录"][index]).font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.primary)
                                    .frame(maxWidth: .infinity).frame(height: 52)
                                    .background(index == mode ? Color.white.opacity(0.95) : Color.clear, in: Capsule())
                            }.buttonStyle(.plain)
                        }
                    }
                    .padding(5).background(Color.white.opacity(0.45), in: Capsule())
                    .padding(.horizontal, 18).padding(.top, 20)

                    HStack {
                        Text("数据来源").font(.system(size: 15, weight: .medium)).foregroundStyle(.primary.opacity(0.65))
                        Spacer()
                        Menu { Button("Noctra") {} } label: {
                            HStack(spacing: 5) {
                                Text("Noctra").font(.system(size: 15, weight: .semibold))
                                Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold))
                            }.foregroundStyle(.primary).padding(.horizontal, 16).frame(height: 40)
                            .background(Color.white.opacity(0.92), in: Capsule())
                        }
                    }.padding(.horizontal, 22).padding(.top, 22)

                    calendarCard.padding(.horizontal, 18).padding(.top, 18)

                    HStack {
                        Text("12月\(selectedDay)日 星期一").font(.system(size: 22, weight: .bold))
                        Spacer()
                        Button {} label: { Text("今天").font(.system(size: 15, weight: .semibold)).padding(.horizontal, 16).frame(height: 36).background(Color.black.opacity(0.06), in: Capsule()) }.buttonStyle(.plain)
                    }.padding(.horizontal, 22).padding(.top, 24)
                    HStack(spacing: 10) {
                        Image(systemName: "calendar.badge.clock").font(.system(size: 18)).foregroundStyle(.secondary)
                        Text("当天暂无播出计划").font(.system(size: 16, weight: .medium)).foregroundStyle(.secondary)
                    }.padding(.horizontal, 18).frame(maxWidth: .infinity, alignment: .leading).frame(height: 74)
                    .background(Color.black.opacity(0.045), in: RoundedRectangle(cornerRadius: 20, style: .continuous)).padding(.horizontal, 18).padding(.top, 12)

                    HStack {
                        Text("我的订阅").font(.system(size: 22, weight: .bold))
                        Text("0").font(.system(size: 15, weight: .medium)).foregroundStyle(.secondary)
                        Spacer()
                        Image(systemName: "arrow.clockwise").font(.system(size: 18, weight: .semibold))
                    }.padding(.horizontal, 22).padding(.top, 26)
                    Text("在剧集详情订阅后查看更新").font(.system(size: 15, weight: .medium)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 10)
                    Spacer(minLength: 80)
                }
            }.scrollIndicators(.hidden)
        }
        .background(Color(red: 0.93, green: 0.93, blue: 0.96).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showReminders) { NewEpisodeReminderSheet() }
    }

    private var calendarCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("2026年12月").font(.system(size: 22, weight: .bold))
                Spacer()
                HStack(spacing: 8) {
                    Button {} label: { Image(systemName: "chevron.left").font(.system(size: 14, weight: .bold)).frame(width: 38, height: 38).background(Color.black.opacity(0.05), in: Circle()) }.buttonStyle(.plain)
                    Button {} label: { Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).frame(width: 38, height: 38).background(Color.black.opacity(0.05), in: Circle()) }.buttonStyle(.plain)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 12) {
                ForEach(weekdays, id: \.self) { Text($0).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary).frame(height: 30) }
                ForEach(0..<2, id: \.self) { _ in Color.clear.frame(height: 36) }
                ForEach(1...31, id: \.self) { day in
                    Button { selectedDay = day } label: {
                        Text("\(day)").font(.system(size: 16, weight: .medium))
                            .foregroundStyle(day == selectedDay ? Color.white : Color.primary)
                            .frame(width: 40, height: 40)
                            .background(day == selectedDay ? Color(red: 0.10, green: 0.62, blue: 0.42) : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }.buttonStyle(.plain)
                }
            }
        }
        .padding(18)
        .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 12, y: 4)
    }
}

// MARK: - 新集提醒

private struct NewEpisodeReminderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var on = false
    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.72, green: 0.72, blue: 0.86), Color(red: 0.78, green: 0.76, blue: 0.80), Color(red: 0.85, green: 0.86, blue: 0.85)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Text("完成").font(.system(size: 17, weight: .semibold)).foregroundStyle(.primary)
                            .padding(.horizontal, 16).frame(height: 40).background(Color.white.opacity(0.5), in: Capsule())
                    }.buttonStyle(.plain)
                }.padding(.horizontal, 18).padding(.top, 30)
                Text("新集提醒").font(.system(size: 34, weight: .bold)).padding(.horizontal, 22).padding(.top, 14)
                HStack(spacing: 8) {
                    Image(systemName: "bell").font(.system(size: 18, weight: .semibold))
                    Text("订阅更新提醒").font(.system(size: 19, weight: .semibold))
                    Spacer()
                    Toggle("", isOn: $on).labelsHidden().tint(Color(red: 0.10, green: 0.55, blue: 0.36))
                }.padding(.horizontal, 22).padding(.top, 24)
                Text("剧集播出日 9:00 提醒；App 在前台每 15 分钟或手动刷新时检查新集与电影入库，首次检查不提醒。App 关闭后不轮询服务器。")
                    .font(.system(size: 14, weight: .medium)).foregroundStyle(.primary.opacity(0.62)).padding(.horizontal, 22).padding(.top, 12)
                Spacer()
            }
        }
        .presentationDragIndicator(.visible)
    }
}

// MARK: - 播放记录

private struct PlayHistoryGlassView: View {
    @State private var layout = "磨砂横幅"

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.32, green: 0.26, blue: 0.22), Color(red: 0.55, green: 0.42, blue: 0.36), Color(red: 0.94, green: 0.94, blue: 0.93)],
                           startPoint: .top, endPoint: .bottom).frame(height: 600).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 14) {
                        BackCircle()
                        HStack(spacing: 2) {
                            Text("播放记录").font(.system(size: 38, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                            Image(systemName: "sparkle").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(red: 0.05, green: 0.82, blue: 0.62)).offset(y: 8)
                        }.lineLimit(1).minimumScaleFactor(0.7)
                        Spacer()
                        Menu {
                            ForEach(["紧凑卡片", "封面网格", "磨砂横幅"], id: \.self) { option in
                                Button { layout = option } label: { if layout == option { Label(option, systemImage: "checkmark") } else { Text(option) } }
                            }
                        } label: {
                            Image(systemName: "line.3.horizontal").font(.system(size: 20, weight: .semibold)).foregroundStyle(.white)
                                .frame(width: 44, height: 44).background(Color.black.opacity(0.42), in: Circle())
                        }
                    }.padding(.horizontal, 16).padding(.top, 66)
                    Text("按时间查看播放记录").font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.82)).padding(.horizontal, 22).padding(.top, 8)

                    HStack {
                        Text("数据来源").font(.system(size: 15, weight: .medium)).foregroundStyle(.primary.opacity(0.65))
                        Spacer()
                        Menu { Button("Noctra") {} } label: {
                            HStack(spacing: 5) {
                                Text("Noctra").font(.system(size: 15, weight: .semibold))
                                Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold))
                            }.foregroundStyle(.primary).padding(.horizontal, 16).frame(height: 40).background(Color.white.opacity(0.92), in: Capsule())
                        }
                    }.padding(.horizontal, 22).padding(.top, 20)

                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 14)).foregroundStyle(Color(red: 0.86, green: 0.58, blue: 0.12))
                        Text("记录未能刷新").font(.system(size: 15, weight: .medium))
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(.secondary)
                        Spacer()
                        Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(.secondary)
                    }.padding(.horizontal, 22).padding(.top, 30)

                    HStack(alignment: .firstTextBaseline) {
                        Text("今天").font(.system(size: 28, weight: .bold))
                        Spacer()
                        Text("\(followSamples.count) 条").font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary)
                    }.padding(.horizontal, 22).padding(.top, 28)
                    Text("2026年12月21日 星期一").font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 4)

                    VStack(spacing: 14) {
                        ForEach(followSamples) { item in FollowResumeCard(item: item, showsClock: true) }
                    }.padding(.horizontal, 18).padding(.top, 16)
                    Spacer(minLength: 80)
                }
            }.scrollIndicators(.hidden)
        }
        .background(Color(red: 0.94, green: 0.94, blue: 0.93).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
    }
}