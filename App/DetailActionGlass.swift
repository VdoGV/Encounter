import SwiftUI
import TVCore

/// The square glass button used on the title page's action row (folder, heart, watchlist, bell).
struct DetailSquareButton: View {
    let symbol: String
    let activeSymbol: String
    let on: Bool
    let label: String
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            Image(systemName: on ? activeSymbol : symbol)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(on ? Color(red: 0.05, green: 0.78, blue: 0.52) : Color.primary)
                .frame(width: 54, height: 54)
                .background(Color.primary.opacity(scheme == .dark ? 0.16 : 0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.primary.opacity(0.06), lineWidth: 1))
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// 加入影单: the poster and title in the middle, ＋新建影单 underneath.
struct AddToListGlassSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    var poster: String? = nil
    @State private var naming = false
    @State private var newName = ""
    @State private var lists: [String] = []

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.80, green: 0.72, blue: 0.76), Color(red: 0.86, green: 0.84, blue: 0.86), Color(red: 0.88, green: 0.90, blue: 0.88)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    HStack {
                        Spacer()
                        Button { dismiss() } label: {
                            Text("完成").font(.system(size: 17, weight: .semibold)).foregroundStyle(.primary)
                                .padding(.horizontal, 16).frame(height: 40).background(Color.white.opacity(0.5), in: Capsule())
                        }.buttonStyle(.plain)
                    }.padding(.horizontal, 18).padding(.top, 24)
                    HStack(spacing: 2) {
                        Text("加入影单").font(.system(size: 34, weight: .heavy, design: .rounded))
                        Image(systemName: "sparkle").font(.system(size: 16, weight: .bold)).foregroundStyle(Color(red: 0.05, green: 0.82, blue: 0.62)).offset(y: 8)
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.top, 14)

                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(LinearGradient(colors: [Color(red: 0.85, green: 0.35, blue: 0.25), Color(red: 0.25, green: 0.30, blue: 0.45)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 116, height: 168)
                        .padding(.top, 30)
                    Text(title).font(.system(size: 18, weight: .bold)).padding(.top, 14)

                    if !lists.isEmpty {
                        VStack(spacing: 8) {
                            ForEach(lists, id: \.self) { name in
                                HStack(spacing: 10) {
                                    Image(systemName: "folder.fill").foregroundStyle(Color(red: 0.20, green: 0.55, blue: 1.0))
                                    Text(name).font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                    Image(systemName: "plus").font(.system(size: 15, weight: .bold))
                                }.padding(.horizontal, 16).frame(height: 52).background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                        }.padding(.horizontal, 22).padding(.top, 18)
                    }

                    Button { newName = ""; naming = true } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus").font(.system(size: 14, weight: .bold))
                            Text("新建影单").font(.system(size: 16, weight: .semibold))
                        }.foregroundStyle(.primary)
                    }.buttonStyle(.plain).padding(.top, 18)

                    if !lists.isEmpty { Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary).padding(.top, 26) }
                    Spacer(minLength: 80)
                }
            }
        }
        .presentationDragIndicator(.visible)
        .alert("新建影单", isPresented: $naming) {
            TextField("影单名称", text: $newName)
            Button("取消", role: .cancel) {}
            Button("创建") { if !newName.isEmpty { lists.append(newName) } }
        }
    }
}
