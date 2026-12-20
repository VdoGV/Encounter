import SwiftUI
import TVCore

/// The secondary pages opened from 添加来源: server setup (Emby / Jellyfin), Plex sign-in, SMB, WebDAV, local folder
/// and the server import/export page. Styled after the same frosted-hero pages as the Library screen.
enum AddSourceDestination: String, Identifiable, Hashable {
    case emby, jellyfin, plex, smb, webdav, local, transfer
    var id: String { rawValue }
}

private struct GlassBackdrop: View {
    var body: some View {
        LinearGradient(colors: [Color(red: 0.42, green: 0.44, blue: 0.38), Color(red: 0.68, green: 0.72, blue: 0.68), Color(red: 0.94, green: 0.94, blue: 0.92)],
                       startPoint: .top, endPoint: .bottom)
            .frame(height: 620)
            .overlay(alignment: .topTrailing) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.16), lineWidth: 26).frame(width: 360, height: 360)
                    Circle().stroke(Color.white.opacity(0.12), lineWidth: 12).frame(width: 230, height: 230)
                }.offset(x: 120, y: -110).blur(radius: 1)
            }
            .ignoresSafeArea()
    }
}

private struct GlassPageHeader: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    var subtitle: String = ""
    var trailingSymbol: String? = nil
    var trailingAction: (() -> Void)? = nil
    var caption: String? = nil
    var badgeSymbol: String? = nil
    var badgeText: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 14) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 44, height: 44).background(Color.black.opacity(0.42), in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.18), lineWidth: 1))
                }.buttonStyle(.plain)
                HStack(spacing: 2) {
                    Text(title).font(.system(size: 40, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.18), radius: 6, y: 2).lineLimit(1).minimumScaleFactor(0.65)
                    Image(systemName: "sparkle").font(.system(size: 18, weight: .bold)).foregroundStyle(Color(red: 0.05, green: 0.82, blue: 0.62)).offset(y: 8)
                }
                Spacer()
                if let badgeSymbol, let badgeText {
                    HStack(spacing: 6) {
                        Image(systemName: badgeSymbol).font(.system(size: 16, weight: .bold))
                        Text(badgeText).font(.system(size: 15, weight: .medium))
                    }.foregroundStyle(.white.opacity(0.9))
                }
                if let trailingSymbol {
                    Button { trailingAction?() } label: {
                        Image(systemName: trailingSymbol).font(.system(size: 20, weight: .semibold)).foregroundStyle(.white)
                            .frame(width: 44, height: 44).background(Color.black.opacity(0.42), in: Circle())
                            .overlay(Circle().stroke(.white.opacity(0.18), lineWidth: 1))
                    }.buttonStyle(.plain)
                }
            }
            if !subtitle.isEmpty {
                Text(subtitle).font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.82))
            }
            if let caption {
                Text(caption).font(.system(size: 13, weight: .regular)).foregroundStyle(.white.opacity(0.72)).padding(.top, 4)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 66)
    }
}

private struct GlassCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .shadow(color: .black.opacity(0.05), radius: 12, y: 4)
    }
}

private struct GlassField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    var showsEye = false
    @State private var hidden = true
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.system(size: 13, weight: .regular)).foregroundStyle(.secondary)
            HStack {
                if showsEye && hidden {
                    SecureField(placeholder, text: $text).textFieldStyle(.plain)
                } else {
                    TextField(placeholder, text: $text).textFieldStyle(.plain)
                }
                if showsEye {
                    Button { hidden.toggle() } label: { Image(systemName: hidden ? "eye" : "eye.slash").foregroundStyle(.secondary) }.buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct GlassPrimaryButton: View {
    let title: String
    var enabled = false
    var action: () -> Void = {}
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: "server.rack").font(.system(size: 20, weight: .bold)).foregroundStyle(Color(white: 0.42))
                Text(title).font(.system(size: 21, weight: .semibold)).foregroundStyle(Color(white: enabled ? 0.14 : 0.42))
            }
            .frame(maxWidth: .infinity).frame(height: 76)
            .background(Color(white: 0.78).opacity(0.9), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }.buttonStyle(.plain).disabled(!enabled)
    }
}

private struct GlassGhostButton: View {
    let symbol: String
    let title: String
    var body: some View {
        Button {} label: {
            HStack(spacing: 10) {
                Image(systemName: symbol).font(.system(size: 18, weight: .semibold))
                Text(title).font(.system(size: 17, weight: .medium))
            }
            .foregroundStyle(Color(white: 0.35)).frame(maxWidth: .infinity).frame(height: 72)
            .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .shadow(color: .black.opacity(0.05), radius: 10, y: 3)
        }.buttonStyle(.plain)
    }
}

private struct ExpandRow: View {
    let symbol: String
    let title: String
    let subtitle: String
    var tint: Color = .green
    @State private var open = false
    var body: some View {
        VStack(spacing: 0) {
            Button { withAnimation(.easeInOut(duration: 0.2)) { open.toggle() } } label: {
                HStack(spacing: 14) {
                    Image(systemName: symbol).font(.system(size: 26, weight: .bold)).foregroundStyle(tint).frame(width: 40, height: 40)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.system(size: 18, weight: .bold)).foregroundStyle(.primary)
                        Text(subtitle).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: open ? "chevron.down" : "chevron.down").font(.system(size: 14, weight: .bold)).foregroundStyle(.primary).rotationEffect(.degrees(open ? 180 : 0))
                }
                .padding(.horizontal, 16).frame(height: 78)
            }.buttonStyle(.plain)
            if open {
                Divider().padding(.horizontal, 16)
                Text("更多选项").font(.system(size: 13)).foregroundStyle(.secondary).padding(16)
            }
        }
        .background(Color.white.opacity(open ? 0.95 : 0.9), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

// MARK: - Emby / Jellyfin 添加服务器

struct ServerSetupGlassView: View {
    let kind: String
    @State private var host = ""
    @State private var port = ""
    @State private var path = ""
    @State private var account = ""
    @State private var password = ""
    @State private var secure = true

    private var isJellyfin: Bool { kind == "Jellyfin" }

    var body: some View {
        ZStack(alignment: .top) {
            GlassBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    GlassPageHeader(title: "添加服务器", trailingSymbol: "list.clipboard.fill")
                    HStack {
                        Text("连接地址").font(.system(size: 16, weight: .semibold))
                        Spacer()
                        Menu {
                            Button("Emby") {}
                            Button("Jellyfin") {}
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: isJellyfin ? "aqi.medium" : "diamond.fill").font(.system(size: 15, weight: .bold)).foregroundStyle(isJellyfin ? Color(red: 0.42, green: 0.28, blue: 0.95) : Color(red: 0.24, green: 0.75, blue: 0.30))
                                Text(kind).font(.system(size: 15, weight: .medium))
                                Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold))
                            }.foregroundStyle(.primary)
                        }
                        Spacer().frame(width: 40)
                        Picker("", selection: $secure) {
                            Text("HTTPS").tag(true)
                            Text("HTTP").tag(false)
                        }.pickerStyle(.segmented).frame(width: 128)
                    }.padding(.horizontal, 22).padding(.top, 20)

                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            GlassField(label: "主机", placeholder: "域名、IP 或完整链接", text: $host)
                            Divider()
                            HStack(spacing: 18) {
                                GlassField(label: "端口", placeholder: "默认 \(secure ? "443" : "8096")", text: $port)
                                GlassField(label: "路径", placeholder: "例如 /\(isJellyfin ? "jellyfin" : "emby")", text: $path)
                            }
                            Divider()
                            HStack(spacing: 12) {
                                Image(systemName: "point.3.connected.trianglepath.dotted").font(.system(size: 18, weight: .bold))
                                Text("资源库测速").font(.system(size: 17, weight: .medium))
                                Spacer()
                                Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold))
                            }.padding(.top, 4)
                        }
                    }.padding(.horizontal, 18).padding(.top, 16)

                    Text("登录账号").font(.system(size: 17, weight: .semibold)).padding(.horizontal, 22).padding(.top, 26)
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            GlassField(label: "账号", placeholder: "服务器账号", text: $account)
                            Divider()
                            GlassField(label: "密码", placeholder: "服务器密码", text: $password, showsEye: true)
                        }
                    }.padding(.horizontal, 18).padding(.top, 12)

                    ExpandRow(symbol: isJellyfin ? "aqi.medium" : "diamond.fill", title: "个性化设置", subtitle: "名称 · 备注 · SVIP · Logo", tint: isJellyfin ? Color(red: 0.42, green: 0.28, blue: 0.95) : Color(red: 0.24, green: 0.75, blue: 0.30))
                        .padding(.horizontal, 18).padding(.top, 22)
                    ExpandRow(symbol: "slider.vertical.3", title: "高级设置", subtitle: "Trakt · STRM · 证书 · 代理", tint: .gray)
                        .padding(.horizontal, 18).padding(.top, 14)

                    VStack(spacing: 14) {
                        GlassPrimaryButton(title: "连接服务器", enabled: !host.isEmpty)
                        GlassGhostButton(symbol: "externaldrive.badge.checkmark", title: "保存服务器草稿")
                    }.padding(.horizontal, 18).padding(.top, 44)
                    Spacer(minLength: 60)
                }
            }.scrollIndicators(.hidden)
        }
        .background(Color(red: 0.94, green: 0.94, blue: 0.92).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Plex

struct PlexGlassView: View {
    var body: some View {
        ZStack(alignment: .top) {
            GlassBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    GlassPageHeader(title: "添加 Plex", subtitle: "用 Plex 账号连接你的片库", badgeSymbol: "chevron.right.2", badgeText: "Plex")
                    HStack(spacing: 22) {
                        Text("① 浏览器授权").font(.system(size: 14, weight: .medium))
                        Text("② 连接服务器").font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary)
                        Spacer()
                    }.padding(.horizontal, 22).padding(.top, 18)

                    GlassCard {
                        VStack(spacing: 0) {
                            Image(systemName: "chevron.right.2").font(.system(size: 46, weight: .black)).foregroundStyle(Color(red: 1.0, green: 0.62, blue: 0.12)).rotationEffect(.degrees(-90)).padding(.top, 6)
                            Text("在浏览器中登录 Plex").font(.system(size: 23, weight: .bold)).padding(.top, 16)
                            Text("前往 Plex 官方页面完成登录与授权，再返回 Noctra 连接你的服务器。")
                                .font(.system(size: 15, weight: .medium)).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(.top, 12)
                            Button {} label: {
                                Text("前往 Plex 登录").font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                                    .frame(maxWidth: .infinity).frame(height: 66)
                                    .background(Color(red: 0.07, green: 0.22, blue: 0.14), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                            }.buttonStyle(.plain).padding(.top, 26)
                            HStack(spacing: 6) {
                                Image(systemName: "lock").font(.system(size: 12, weight: .semibold))
                                Text("Plex 官方授权").font(.system(size: 13, weight: .medium))
                            }.foregroundStyle(.secondary).padding(.top, 16)
                        }.frame(maxWidth: .infinity)
                    }.padding(.horizontal, 18).padding(.top, 18)

                    Text("账号与密码在 Plex 页面输入。Noctra 使用授权结果连接服务器。")
                        .font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 18)

                    ExpandRow(symbol: "chevron.right.2", title: "个性化设置", subtitle: "名称 · 备注 · SVIP · Logo", tint: Color(red: 1.0, green: 0.62, blue: 0.12))
                        .padding(.horizontal, 18).padding(.top, 18)
                    Spacer(minLength: 80)
                }
            }.scrollIndicators(.hidden)
        }
        .background(Color(red: 0.94, green: 0.94, blue: 0.92).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - SMB / WebDAV

struct FileSourceGlassView: View {
    let kind: AddSourceDestination
    @State private var name = ""
    @State private var note = ""
    @State private var address = ""
    @State private var user = ""
    @State private var password = ""

    private var isSMB: Bool { kind == .smb }
    private var title: String { isSMB ? "添加 SMB" : "添加 WebDAV" }
    private var subtitle: String { isSMB ? "连接局域网共享文件夹" : "连接网盘与远程目录" }
    private var sectionTitle: String { isSMB ? "共享地址" : "WebDAV 地址" }
    private var placeholder: String { isSMB ? "smb://主机/共享名" : "https://主机/dav" }
    private var button: String { isSMB ? "添加 SMB" : "添加 WebDAV" }

    var body: some View {
        ZStack(alignment: .top) {
            GlassBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    GlassPageHeader(title: title, subtitle: subtitle, badgeSymbol: isSMB ? "externaldrive.fill" : "cloud.fill", badgeText: isSMB ? "SMB" : "WebDAV")
                    HStack(spacing: 12) {
                        Image(systemName: isSMB ? "externaldrive.fill" : "cloud.fill").font(.system(size: 30, weight: .semibold)).foregroundStyle(isSMB ? Color(red: 0.62, green: 0.67, blue: 0.74) : Color(red: 0.36, green: 0.62, blue: 0.98)).frame(width: 44)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("添加 \(isSMB ? "SMB" : "WebDAV") 来源").font(.system(size: 17, weight: .bold))
                            Text(isSMB ? "连接局域网内的共享文件夹。" : "使用完整 WebDAV 地址连接远程目录。").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
                        }
                    }.padding(.horizontal, 22).padding(.top, 20)

                    Text("来源信息 · 选填").font(.system(size: 16, weight: .semibold)).padding(.horizontal, 22).padding(.top, 26)
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            GlassField(label: "名称", placeholder: "显示名称", text: $name)
                            Divider()
                            GlassField(label: "备注", placeholder: "用途或其他说明", text: $note)
                        }
                    }.padding(.horizontal, 18).padding(.top, 12)

                    Text(sectionTitle).font(.system(size: 17, weight: .semibold)).padding(.horizontal, 22).padding(.top, 24)
                    GlassCard { GlassField(label: "完整地址", placeholder: placeholder, text: $address) }
                        .padding(.horizontal, 18).padding(.top, 12)

                    Text("访问账号 · 选填").font(.system(size: 17, weight: .semibold)).padding(.horizontal, 22).padding(.top, 24)
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            GlassField(label: "用户名", placeholder: "留空表示匿名访问", text: $user)
                            Divider()
                            GlassField(label: "密码", placeholder: "访问密码", text: $password, showsEye: true)
                        }
                    }.padding(.horizontal, 18).padding(.top, 12)

                    GlassPrimaryButton(title: button, enabled: !address.isEmpty).padding(.horizontal, 18).padding(.top, 36)
                    Text("文件来源不提供影片资料，观看进度保存在本机。").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 16)
                    Spacer(minLength: 60)
                }
            }.scrollIndicators(.hidden)
        }
        .background(Color(red: 0.94, green: 0.94, blue: 0.92).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - 本地

struct LocalFolderGlassView: View {
    @State private var name = ""
    @State private var note = ""
    @State private var picked = false
    var body: some View {
        ZStack(alignment: .top) {
            GlassBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    GlassPageHeader(title: "添加本地", subtitle: "添加本地文件夹", badgeSymbol: "folder.fill", badgeText: "本地")
                    HStack(spacing: 12) {
                        Image(systemName: "folder.fill").font(.system(size: 30, weight: .semibold)).foregroundStyle(Color(red: 0.28, green: 0.62, blue: 1.0)).frame(width: 44)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("选择本地文件夹").font(.system(size: 17, weight: .bold))
                            Text("选择一个文件夹，只访问你选定的目录。").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
                        }
                    }.padding(.horizontal, 22).padding(.top, 20)

                    Text("来源信息 · 选填").font(.system(size: 16, weight: .semibold)).padding(.horizontal, 22).padding(.top, 26)
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            GlassField(label: "名称", placeholder: "显示名称", text: $name)
                            Divider()
                            GlassField(label: "备注", placeholder: "用途或其他说明", text: $note)
                        }
                    }.padding(.horizontal, 18).padding(.top, 12)

                    Button { picked = true } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 8) {
                                Image(systemName: "folder.fill").font(.system(size: 30, weight: .semibold)).foregroundStyle(Color(red: 0.05, green: 0.42, blue: 0.26))
                                Text("选择文件夹").font(.system(size: 22, weight: .bold)).foregroundStyle(.primary)
                                Text("通过系统文件选择器，选择本机或 iCloud 文件夹").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 16, weight: .bold)).foregroundStyle(.primary)
                        }
                        .padding(20)
                        .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .shadow(color: .black.opacity(0.05), radius: 12, y: 4)
                    }.buttonStyle(.plain).padding(.horizontal, 18).padding(.top, 22)

                    Text("保留所选文件夹的访问权限。目录移动或权限失效后，可重新选择。").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 14)
                    GlassPrimaryButton(title: "添加文件夹", enabled: picked).padding(.horizontal, 18).padding(.top, 26)
                    Text("添加后可在本地媒体库扫描、识别影片与季集，观看进度保存在本机。").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 14)
                    Spacer(minLength: 60)
                }
            }.scrollIndicators(.hidden)
        }
        .background(Color(red: 0.94, green: 0.94, blue: 0.92).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - 服务器 导入 / 导出

struct ServerTransferGlassView: View {
    @State private var exporting = false
    @State private var selected: Set<String> = []
    private let servers: [(id: String, name: String, host: String)] = [
        ("yuchu", "予初（公益服）", "yuchu.tv"),
        ("chapanda", "ChaPanda", "live.chapanda.sbs"),
    ]
    var body: some View {
        ZStack(alignment: .top) {
            GlassBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    GlassPageHeader(title: "服务器", subtitle: "单个或批量 · JSON / ZIP")
                    HStack(spacing: 0) {
                        segment(title: "导入", active: !exporting) { withAnimation(.easeInOut(duration: 0.2)) { exporting = false } }
                        segment(title: "导出", active: exporting) { withAnimation(.easeInOut(duration: 0.2)) { exporting = true } }
                    }
                    .padding(5)
                    .background(Color.white.opacity(0.95), in: Capsule())
                    .padding(.horizontal, 18).padding(.top, 20)

                    if !exporting {
                        Text("选择配置").font(.system(size: 15, weight: .semibold)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 26)
                        Button {} label: {
                            HStack(spacing: 12) {
                                Image(systemName: "folder.fill").font(.system(size: 18, weight: .semibold))
                                Text("选择 JSON / ZIP").font(.system(size: 19, weight: .semibold))
                                Spacer()
                                Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 18).frame(height: 86)
                            .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 30, style: .continuous))
                        }.buttonStyle(.plain).padding(.horizontal, 18).padding(.top, 10)
                        Text("支持单个 JSON、服务器数组，以及包含多份 JSON 的 ZIP。导入前可核对名称、备注与连接信息。")
                            .font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 16)
                    } else {
                        Text("导出格式").font(.system(size: 15, weight: .semibold)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 26)
                        GlassCard {
                            VStack(spacing: 12) {
                                HStack {
                                    Image(systemName: "folder.fill").font(.system(size: 18))
                                    Text("文件格式").font(.system(size: 19, weight: .semibold))
                                    Spacer()
                                    Text("JSON").font(.system(size: 17, weight: .medium)).foregroundStyle(.secondary)
                                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(.secondary)
                                }
                                Divider()
                                Toggle(isOn: .constant(false)) {
                                    Label("包含登录凭据", systemImage: "lock.fill").font(.system(size: 19, weight: .semibold))
                                }
                            }
                        }.padding(.horizontal, 18).padding(.top, 10)

                        HStack {
                            Text("所选服务器").font(.system(size: 15, weight: .semibold)).foregroundStyle(.secondary)
                            Spacer()
                            Text("\(selected.count) / \(servers.count)").font(.system(size: 17, weight: .semibold))
                        }.padding(.horizontal, 22).padding(.top, 22)
                        HStack(spacing: 12) {
                            Button("全选") { selected = Set(servers.map(\.id)) }
                            Button("取消全选") { selected.removeAll() }
                        }
                        .font(.system(size: 14, weight: .medium)).buttonStyle(.plain)
                        .padding(.horizontal, 22).padding(.top, 10)

                        VStack(spacing: 10) {
                            ForEach(servers, id: \.id) { server in
                                Button { if selected.contains(server.id) { selected.remove(server.id) } else { selected.insert(server.id) } } label: {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Image(systemName: "diamond.fill").font(.system(size: 26)).foregroundStyle(Color(red: 0.24, green: 0.75, blue: 0.30))
                                            Image(systemName: "play.fill").font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(server.name).font(.system(size: 19, weight: .bold)).foregroundStyle(.primary)
                                            Text(server.host).font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: selected.contains(server.id) ? "checkmark" : "plus").font(.system(size: 20, weight: .bold)).foregroundStyle(.primary)
                                    }
                                    .padding(.horizontal, 18).frame(height: 78)
                                    .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                                }.buttonStyle(.plain)
                            }
                        }.padding(.horizontal, 18).padding(.top, 14)

                        Text("导出所选（\(selected.count)）").font(.system(size: 16, weight: .semibold)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 22)
                        Text("仅导出连接配置，导入后需填写密码或重新登录。").font(.system(size: 15, weight: .medium)).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 16)
                    }
                    Spacer(minLength: 80)
                }
            }.scrollIndicators(.hidden)
        }
        .background(Color(red: 0.94, green: 0.94, blue: 0.92).ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func segment(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 18, weight: .semibold)).foregroundStyle(.primary)
                .frame(maxWidth: .infinity).frame(height: 54)
                .background(active ? Color.white : Color.clear, in: Capsule())
                .shadow(color: active ? .black.opacity(0.06) : .clear, radius: 6, y: 2)
        }.buttonStyle(.plain)
    }
}

extension View {
    /// The little emblem + title shown on the right of a secondary page's header.
    func glassHeaderBadge(symbol: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold))
            Text(text).font(.system(size: 15, weight: .medium))
        }.foregroundStyle(.white)
    }
}