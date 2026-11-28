#if os(iOS)
import SwiftUI
import TVCore

/// The two players Encounter carries, chosen from a menu over the page (a long press on Discover, or on the
/// music player's corner button). Its look follows the app's own menus: a material sheet, a quiet header, rows
/// with the icon on the right.
@MainActor @Observable final class PlayerMenuState {
    static let shared = PlayerMenuState()
    var isOpen = false
    func open() { isOpen = true }
    func close() { isOpen = false }
}

struct PlayerMenuOverlay: View {
    @AppStorage("encounterMusicMode") private var musicMode = false

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottomLeading) {
                Color.clear.contentShape(Rectangle())
                    .onTapGesture { PlayerMenuState.shared.close() }
                PlayerMenuPanel(musicMode: $musicMode)
                    .padding(.leading, 16)
                    .padding(.bottom, bottomInset(proxy))
            }
            .ignoresSafeArea()
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .bottomLeading)))
    }

    /// Above the dock on the video player, near the bottom edge on the music one.
    private func bottomInset(_ proxy: GeometryProxy) -> CGFloat {
        musicMode ? 96 : 104
    }
}

private struct PlayerMenuPanel: View {
    @Binding var musicMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(L10n.text("打开"))
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 22).padding(.top, 16).padding(.bottom, 10)
            row(L10n.text("影视"), symbol: "play.rectangle", selected: !musicMode) { musicMode = false }
            divider
            row(L10n.text("音乐"), symbol: "music.note", selected: musicMode) { musicMode = true }
            Spacer(minLength: 8)
        }
        .frame(width: 262)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.6)
        }
        .shadow(color: .black.opacity(0.18), radius: 28, y: 12)
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.07))
            .frame(height: 0.7)
            .padding(.leading, 22)
    }

    private func row(_ title: String, symbol: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.24)) { action() }
            PlayerMenuState.shared.close()
        } label: {
            HStack(spacing: 12) {
                Text(title)
                    .font(.system(size: 17, weight: selected ? .semibold : .regular))
                    .foregroundStyle(.primary)
                Spacer(minLength: 0)
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(selected ? Brand.accent : .primary)
            }
            .padding(.horizontal, 22)
            .frame(height: 54)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                        .padding(.horizontal, 8)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
#endif
