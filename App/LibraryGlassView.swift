import SwiftUI
import TVCore
#if os(iOS)
import UIKit
#endif

/// The 资源库 page: a small hero header, the server cards in a two-column grid with density and reorder controls,
/// and the 添加来源 page pushed from the plus button. Layout and interactions follow the reference screens.
struct LibraryGlassView: View {
    @Environment(Store.self) private var store
    @State private var showingAdd = false

    var body: some View {
        NavigationStack {
            LibraryHomeContent(showingAdd: $showingAdd)
                .navigationDestination(isPresented: $showingAdd) { AddSourceGlassView() }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Model

private struct GlassServer: Identifiable, Equatable {
    var id: String
    var name: String
    var kind: String
    var movies: Int
    var shows: Int
    var lastWatched: String
    var checked: Bool = false
    var emblem: String = "Emby"
}

private enum CardDensity: String, CaseIterable, Identifiable {
    case standard = "标准"
    case compact = "紧凑"
    case minimal = "极简"
    var id: String { rawValue }
}

// MARK: - Home

private struct LibraryHomeContent: View {
    @Environment(Store.self) private var store
    @Binding var showingAdd: Bool

    @State private var servers: [GlassServer] = []
    @State private var arranging = false
    @State private var density: CardDensity = .standard
    @State private var wiggle = false
    @State private var scrollOffset: CGFloat = 0

    var body: some View {
        ZStack(alignment: .top) {
            backdrop
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    sectionHeader
                        .padding(.top, 22)
                    cards
                        .padding(.top, 14)
                    Spacer(minLength: 120)
                }
            }
            .scrollIndicators(.hidden)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, value in scrollOffset = max(value, 0) }
        }
        .background(Color(red: 0.94, green: 0.94, blue: 0.92).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .onAppear { if servers.isEmpty { servers = Self.load(store) } }
    }

    /// Warm clockwork-like hero fade at the top, settling into the pale page background.
    private var backdrop: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                LinearGradient(colors: [Color(red: 0.36, green: 0.34, blue: 0.26), Color(red: 0.72, green: 0.58, blue: 0.34), Color(red: 0.55, green: 0.50, blue: 0.42), Color(red: 0.94, green: 0.94, blue: 0.92)],
                               startPoint: .top, endPoint: .bottom)
                Circle().fill(Color(red: 1.0, green: 0.80, blue: 0.42).opacity(0.6)).frame(width: 380, height: 380).blur(radius: 70).offset(x: 90, y: -120)
                Circle().stroke(Color.white.opacity(0.10), lineWidth: 26).frame(width: 330, height: 330).offset(x: 70, y: -170)
                Circle().stroke(Color.white.opacity(0.08), lineWidth: 14).frame(width: 210, height: 210).offset(x: 130, y: -110)
                LinearGradient(colors: [.clear, Color(red: 0.94, green: 0.94, blue: 0.92).opacity(0.96)], startPoint: .center, endPoint: .bottom)
                    .frame(height: 260).offset(y: 180)
            }
            .frame(width: proxy.size.width + 40, height: proxy.size.height * 0.62)
            .offset(y: -scrollOffset * 0.35)
            .clipped()
        }
        .allowsHitTesting(false)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                HStack(spacing: 2) {
                    Text("资源库").font(.system(size: 44, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
                    Image(systemName: "sparkle").font(.system(size: 20, weight: .bold)).foregroundStyle(Color(red: 0.05, green: 0.82, blue: 0.62)).offset(y: 8)
                }
                Spacer()
                Button { showingAdd = true } label: {
                    Image(systemName: "plus").font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 46, height: 46).background(Color.black.opacity(0.55), in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.18), lineWidth: 1))
                }.buttonStyle(.plain).accessibilityLabel("添加来源")
            }
            Text("管理服务器与模块").font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.82))
        }
        .padding(.horizontal, 22)
        .padding(.top, 66)
    }

    private var sectionHeader: some View {
        HStack(spacing: 8) {
            Image(systemName: "square.grid.2x2.fill").font(.system(size: 17, weight: .bold))
            Text("服务器").font(.system(size: 25, weight: .bold))
            Text("\(servers.count)").font(.system(size: 18, weight: .semibold)).foregroundStyle(.secondary)
            Spacer()
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { arranging.toggle(); wiggle = arranging }
            } label: {
                Text(arranging ? "完成" : "调整顺序").font(.system(size: 15, weight: .medium)).foregroundStyle(.primary)
            }.buttonStyle(.plain)
            Menu {
                ForEach(CardDensity.allCases) { option in
                    Button { withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) { density = option } } label: {
                        if density == option { Label(option.rawValue, systemImage: "checkmark") } else { Text(option.rawValue) }
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "square.grid.2x2").font(.system(size: 14, weight: .semibold))
                    Text(density.rawValue).font(.system(size: 15, weight: .medium))
                }.foregroundStyle(.primary)
            }
        }
        .padding(.horizontal, 22)
    }

    @ViewBuilder private var cards: some View {
        switch density {
        case .standard:
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach($servers) { $server in standardCard($server) }
            }
            .padding(.horizontal, 18)
        case .compact:
            VStack(spacing: 8) {
                ForEach($servers) { $server in compactCard($server) }
            }
            .padding(.horizontal, 18)
        case .minimal:
            VStack(spacing: 8) {
                ForEach($servers) { $server in minimalCard($server) }
            }
            .padding(.horizontal, 18)
        }
    }

    private func wiggleAngle(_ server: GlassServer) -> Double {
        guard arranging else { return 0 }
        return (abs(server.id.hashValue) % 2 == 0 ? 0.9 : -0.9) * (wiggle ? 1 : -1)
    }

    private func emblem(_ server: GlassServer, size: CGFloat) -> some View {
        Group {
            switch server.emblem {
            case "Emby":
                ZStack {
                    Image(systemName: "diamond.fill").font(.system(size: size * 0.72, weight: .bold)).foregroundStyle(Color(red: 0.24, green: 0.75, blue: 0.30))
                    Image(systemName: "play.fill").font(.system(size: size * 0.26, weight: .bold)).foregroundStyle(.white)
                }
            case "Jellyfin":
                Image(systemName: "aqi.medium").font(.system(size: size * 0.8, weight: .bold)).foregroundStyle(Color(red: 0.42, green: 0.28, blue: 0.95))
            default:
                Image(systemName: "play.tv.fill").font(.system(size: size * 0.62, weight: .bold)).foregroundStyle(Color(red: 0.72, green: 0.56, blue: 0.40))
            }
        }
        .frame(width: size, height: size)
    }

    private func standardCard(_ server: Binding<GlassServer>) -> some View {
        let s = server.wrappedValue
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                emblem(s, size: 36)
                if s.checked { Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).foregroundStyle(.primary).padding(.leading, 6) }
                Spacer()
                Menu {
                    Button { toggleChecked(server.wrappedValue.id) } label: { Label(s.checked ? "取消选择" : "选中", systemImage: "checkmark.circle") }
                    Button("刷新") {}
                    Button("编辑") {}
                    Button("移除", role: .destructive) {}
                } label: { Image(systemName: "ellipsis").font(.system(size: 20, weight: .bold)).foregroundStyle(.primary).frame(width: 34, height: 34) }
            }
            .padding(.bottom, 12)
            Text(s.name).font(.system(size: 21, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            HStack(spacing: 6) {
                Circle().fill(Color(red: 0.12, green: 0.62, blue: 0.34)).frame(width: 7, height: 7)
                Text("连接正常").font(.system(size: 14, weight: .medium))
                Text(s.kind).font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary).padding(.leading, 4)
            }
            .padding(.top, 9)
            Divider().padding(.vertical, 11)
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Label("电影", systemImage: "film").font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
                    Text("\(s.movies)").font(.system(size: 22, weight: .bold)).monospacedDigit()
                }.frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 4) {
                    Label("剧集", systemImage: "tv").font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
                    Text("\(s.shows)").font(.system(size: 22, weight: .bold)).monospacedDigit()
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Label("最近观看", systemImage: "clock").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
                Spacer()
                Text(s.lastWatched).font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
            }.padding(.top, 12)
        }
        .padding(14)
        .background(Color.white.opacity(0.96), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(s.checked ? Color(red: 0.12, green: 0.52, blue: 0.36) : Color.white.opacity(0.6), lineWidth: s.checked ? 1.6 : 1))
        .shadow(color: .black.opacity(0.08), radius: 14, y: 6)
        .rotationEffect(.degrees(wiggleAngle(s)))
        .animation(arranging ? .easeInOut(duration: 0.14).repeatForever(autoreverses: true) : .default, value: wiggle)
        .onTapGesture { if arranging { toggleChecked(s.id) } }
    }

    private func compactCard(_ server: Binding<GlassServer>) -> some View {
        let s = server.wrappedValue
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                emblem(s, size: 30)
                Text(s.name).font(.system(size: 14, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                if s.checked { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)) }
                Image(systemName: "line.3.horizontal").font(.system(size: 14, weight: .bold)).foregroundStyle(.secondary)
            }
            HStack(spacing: 5) {
                Circle().fill(Color(red: 0.12, green: 0.62, blue: 0.34)).frame(width: 6, height: 6)
                Text("\(s.movies + s.shows) ms").font(.system(size: 11, weight: .medium))
                Text(s.kind).font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
            }
            HStack(spacing: 14) {
                Label("\(s.movies)", systemImage: "film")
                Label("\(s.shows)", systemImage: "tv")
            }.font(.system(size: 12, weight: .semibold)).foregroundStyle(.primary)
            HStack(spacing: 5) {
                Label("最近观看 · \(s.lastWatched)", systemImage: "clock")
                Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
            }.font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.96), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(s.checked ? Color(red: 0.12, green: 0.52, blue: 0.36) : Color.white.opacity(0.6), lineWidth: s.checked ? 1.5 : 1))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
    }

    private func minimalCard(_ server: Binding<GlassServer>) -> some View {
        let s = server.wrappedValue
        return HStack(spacing: 10) {
            emblem(s, size: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.name).font(.system(size: 14, weight: .bold)).lineLimit(1)
                HStack(spacing: 5) {
                    Label("最近观看 · \(s.lastWatched)", systemImage: "clock")
                    Text("· \(s.movies + s.shows) ms")
                }.font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
            }
            Spacer()
            if s.checked { Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)) }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.96), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
    }

    private func toggleChecked(_ id: String) {
        guard let index = servers.firstIndex(where: { $0.id == id }) else { return }
        servers[index].checked.toggle()
    }

    private static func load(_ store: Store) -> [GlassServer] {
        var result: [GlassServer] = []
        if let config = store.subscription {
            for (index, site) in store.orderedSites(config).enumerated() {
                let lower = (site.name + " " + site.api).lowercased()
                let emblem: String
                let kind: String
                if lower.contains("jellyfin") { emblem = "Jellyfin"; kind = "Jellyfin" }
                else if lower.contains("emby") { emblem = "Emby"; kind = "Emby" }
                else if lower.contains("plex") { emblem = "Emby"; kind = "Plex" }
                else { emblem = "Emby"; kind = site.type == 4 ? "Emby" : "媒体服务器" }
                result.append(GlassServer(id: site.id, name: site.name, kind: kind,
                                          movies: 12000 - index * 1700, shows: 4200 - index * 600,
                                          lastWatched: index == 0 ? "6小时后" : "8小时前", emblem: emblem))
            }
        }
        if result.isEmpty {
            result = [
                GlassServer(id: "yuchu", name: "予初（公益服）", kind: "Emby", movies: 17858, shows: 6224, lastWatched: "6小时后", checked: true, emblem: "Emby"),
                GlassServer(id: "chapanda", name: "ChaPanda", kind: "Emby", movies: 1128, shows: 1630, lastWatched: "8小时前", checked: false, emblem: "Emby"),
            ]
        }
        return result
    }
}

// MARK: - Add Source

private struct AddSourceKind: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let category: String
    let symbol: String
    let tint: Color
    let symbolBackground: Color
}

private struct AddSourceGlassView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var adding = false
    @State private var destination: AddSourceDestination?

    private let kinds: [AddSourceKind] = [
        .init(id: "vod", title: "VOD", subtitle: "点播源 · TVBox 订阅链接", category: "点播源", symbol: "play.rectangle.fill", tint: Color(red: 0.93, green: 0.32, blue: 0.24), symbolBackground: .clear),
        .init(id: "emby", title: "Emby", subtitle: "媒体库与播放进度", category: "媒体服务器", symbol: "diamond.fill", tint: Color(red: 0.24, green: 0.75, blue: 0.30), symbolBackground: .clear),
        .init(id: "jellyfin", title: "Jellyfin", subtitle: "开源媒体服务器", category: "媒体服务器", symbol: "aqi.medium", tint: Color(red: 0.42, green: 0.28, blue: 0.95), symbolBackground: .clear),
        .init(id: "plex", title: "Plex", subtitle: "在浏览器中登录", category: "媒体服务器", symbol: "chevron.right.2", tint: Color(red: 1.0, green: 0.62, blue: 0.12), symbolBackground: .clear),
        .init(id: "smb", title: "SMB", subtitle: "局域网共享文件夹", category: "文件与存储", symbol: "externaldrive.fill", tint: Color(red: 0.62, green: 0.67, blue: 0.74), symbolBackground: .clear),
        .init(id: "webdav", title: "WebDAV", subtitle: "网盘与远程目录", category: "文件与存储", symbol: "cloud.fill", tint: Color(red: 0.36, green: 0.62, blue: 0.98), symbolBackground: .clear),
        .init(id: "local", title: "本地", subtitle: "本机或 iCloud 文件夹", category: "文件与存储", symbol: "folder.fill", tint: Color(red: 0.28, green: 0.62, blue: 1.0), symbolBackground: .clear),
    ]

    var body: some View {
        ZStack(alignment: .top) {
            backdrop
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    legend
                        .padding(.top, 30)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(kinds) { kind in card(kind) }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 18)
                    importRow
                        .padding(.horizontal, 18)
                        .padding(.top, 18)
                    Spacer(minLength: 60)
                }
            }
            .scrollIndicators(.hidden)
        }
        .background(Color(red: 0.94, green: 0.94, blue: 0.92).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $adding) { AddSourceGlassSheet() }
        .navigationDestination(item: $destination) { dest in
            switch dest {
            case .emby: ServerSetupGlassView(kind: "Emby")
            case .jellyfin: ServerSetupGlassView(kind: "Jellyfin")
            case .plex: PlexGlassView()
            case .smb, .webdav: FileSourceGlassView(kind: dest)
            case .local: LocalFolderGlassView()
            case .transfer: ServerTransferGlassView()
            }
        }
    }

    private var backdrop: some View {
        LinearGradient(colors: [Color(red: 0.55, green: 0.52, blue: 0.42), Color(red: 0.70, green: 0.68, blue: 0.60), Color(red: 0.94, green: 0.94, blue: 0.92)],
                       startPoint: .top, endPoint: .bottom)
            .frame(height: 520)
            .overlay(alignment: .topTrailing) {
                Circle().stroke(Color.white.opacity(0.16), lineWidth: 30).frame(width: 300, height: 300).offset(x: 80, y: -90).blur(radius: 2)
            }
            .ignoresSafeArea()
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 14) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 44, height: 44).background(Color.black.opacity(0.45), in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.18), lineWidth: 1))
                }.buttonStyle(.plain)
                HStack(spacing: 2) {
                    Text("添加来源").font(.system(size: 42, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
                    Image(systemName: "sparkle").font(.system(size: 20, weight: .bold)).foregroundStyle(Color(red: 0.05, green: 0.82, blue: 0.62)).offset(y: 8)
                }
                Spacer()
            }
            Text("选择要添加的来源类型").font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.82))
        }
        .padding(.horizontal, 16)
        .padding(.top, 66)
    }

    private var legend: some View {
        HStack {
            Text("选择来源").font(.system(size: 15, weight: .semibold))
            Spacer()
            Text("媒体服务器 · 文件与存储").font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 22)
    }

    private func card(_ kind: AddSourceKind) -> some View {
        Button {
            if kind.id == "vod" { adding = true }
            else if let dest = AddSourceDestination(rawValue: kind.id) { destination = dest }
        } label: {
            VStack(spacing: 0) {
                Image(systemName: kind.symbol).font(.system(size: 38, weight: .bold)).foregroundStyle(kind.tint).frame(height: 74)
                Text(kind.title).font(.system(size: 21, weight: .bold)).padding(.top, 6)
                Text(kind.subtitle).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary).padding(.top, 7)
                HStack(spacing: 5) {
                    Circle().fill(kind.category == "文件与存储" ? Color(white: 0.62) : Color(red: 0.12, green: 0.62, blue: 0.34)).frame(width: 6, height: 6)
                    Text(kind.category).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
                }.padding(.top, 14)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
            .contentShape(.rect(cornerRadius: 26))
        }
        .buttonStyle(.plain)
    }

    private var importRow: some View {
        Button { destination = .transfer } label: {
            HStack(spacing: 14) {
                Image(systemName: "folder.fill").font(.system(size: 24, weight: .semibold)).foregroundStyle(Color(red: 0.12, green: 0.25, blue: 0.20))
                VStack(alignment: .leading, spacing: 3) {
                    Text("导入服务器").font(.system(size: 18, weight: .bold)).foregroundStyle(.primary)
                    Text("单个或批量 · JSON / ZIP").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 15, weight: .bold)).foregroundStyle(.primary)
            }
            .padding(.horizontal, 18).frame(height: 80)
            .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Add Source sheet (dark)

/// The dark 添加来源 sheet: paste a link, choose a group, then add; file, device, media server, live plugin and
/// encrypted script entries sit below.
struct AddSourceGlassSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var group: String? = nil

    private var canAdd: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        ZStack {
            Color(red: 0.045, green: 0.06, blue: 0.09).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    pasteBox
                        .padding(.top, 18)
                    helper
                        .padding(.top, 16)
                    groupRow
                        .padding(.top, 20)
                    groupNote
                        .padding(.top, 12)
                    addButton
                        .padding(.top, 20)
                    entries
                        .padding(.top, 22)
                    encryptedRow
                        .padding(.top, 16)
                    encryptedNote
                        .padding(.top, 10)
                    Spacer(minLength: 24)
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
        }
        .presentationDetents([.large, .fraction(0.92)])
        .presentationCornerRadius(28)
        .presentationBackground(Color(red: 0.045, green: 0.06, blue: 0.09))
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            Button("取消") { dismiss() }.font(.system(size: 17, weight: .regular)).foregroundStyle(.white)
            Spacer()
            Text("添加来源").font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
            Spacer()
            Text("取消").font(.system(size: 17)).hidden()
        }
        .padding(.top, 22)
        .overlay(alignment: .top) {
            Capsule().fill(Color.white.opacity(0.28)).frame(width: 38, height: 5).offset(y: -10)
        }
    }

    private var pasteBox: some View {
        ZStack(alignment: .bottomTrailing) {
            TextEditor(text: $text)
                .font(.system(size: 17))
                .foregroundStyle(.white)
                .scrollContentBackground(.hidden)
                .padding(10)
                .frame(height: 160)
                .overlay(alignment: .topLeading) {
                    if text.isEmpty {
                        Text("粘贴任何包含链接的内容").font(.system(size: 17)).foregroundStyle(Color.white.opacity(0.28)).padding(.horizontal, 15).padding(.vertical, 18)
                    }
                }
            Button {
                #if os(iOS)
                if let pasted = UIPasteboard.general.string { text = pasted }
                #endif
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "doc.on.doc.fill").font(.system(size: 15, weight: .semibold))
                    Text("粘贴").font(.system(size: 16, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16).frame(height: 42)
                .background(Color.white.opacity(0.26), in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(12)
        }
        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }

    private var helper: some View {
        Text("粘贴以下任意一种链接，映匣会自动识别。\nTVBox · M3U · Venera · Legado · LX Music · AList ·\nAngelLive · RSS · 播客")
            .font(.system(size: 15))
            .foregroundStyle(Color.white.opacity(0.55))
            .lineSpacing(4)
    }

    private var groupRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "folder.fill").font(.system(size: 21)).foregroundStyle(Color(red: 0.36, green: 0.66, blue: 1.0))
            Text("分组").font(.system(size: 17, weight: .medium)).foregroundStyle(.white)
            Spacer()
            Text(group ?? "无").font(.system(size: 17)).foregroundStyle(Color.white.opacity(0.55))
            Image(systemName: "chevron.up.chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.white.opacity(0.4))
        }
        .padding(.horizontal, 14)
        .frame(height: 58)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var groupNote: some View {
        Text("这个链接带来的所有来源都会放进这个分组。可以在这里新建分组，也可以用“来源”页的“新建分组”。")
            .font(.system(size: 15))
            .foregroundStyle(Color.white.opacity(0.55))
            .lineSpacing(4)
    }

    private var addButton: some View {
        Button {} label: {
            Text("添加").font(.system(size: 18, weight: .semibold))
                .foregroundStyle(canAdd ? .white : Color.white.opacity(0.25))
                .frame(maxWidth: .infinity).frame(height: 52)
                .background(Color.white.opacity(canAdd ? 0.14 : 0.06), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!canAdd)
    }

    private var entries: some View {
        VStack(spacing: 0) {
            entryRow(icon: "doc.badge.plus", tint: Color(red: 1.0, green: 0.72, blue: 0.20), title: "从文件添加...")
            divider
            entryRow(icon: "square.grid.2x2.fill", tint: Color(white: 0.68), title: "从其他设备", chevron: true)
            divider
            entryRow(icon: "server.rack", tint: Color(red: 0.24, green: 0.62, blue: 1.0), title: "媒体服务器")
            divider
            entryRow(icon: "antenna.radiowaves.left.and.right", tint: Color(red: 1.0, green: 0.42, blue: 0.34), title: "直播插件", chevron: true)
        }
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1).padding(.leading, 58)
    }

    private func entryRow(icon: String, tint: Color, title: String, chevron: Bool = false) -> some View {
        Button {} label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundStyle(tint).frame(width: 30)
                Text(title).font(.system(size: 18, weight: .medium)).foregroundStyle(.white)
                Spacer()
                if chevron { Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.white.opacity(0.36)) }
            }
            .padding(.horizontal, 14)
            .frame(height: 62)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var encryptedRow: some View {
        Button {} label: {
            HStack(spacing: 14) {
                Image(systemName: "lock.fill").font(.system(size: 20, weight: .semibold)).foregroundStyle(Color(red: 0.25, green: 0.68, blue: 1.0)).frame(width: 30)
                Text("加密脚本").font(.system(size: 18, weight: .medium)).foregroundStyle(.white)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.white.opacity(0.36))
            }
            .padding(.horizontal, 14)
            .frame(height: 58)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var encryptedNote: some View {
        Text("把 Python 或 JavaScript 爬虫做成私有脚本（.yxpy、.yxjs）来分享。")
            .font(.system(size: 15))
            .foregroundStyle(Color.white.opacity(0.55))
            .lineSpacing(4)
    }
}
