#if os(iOS)
import SwiftUI
import TVCore

/// The music player on its own (Encounter): the app in music mode shows only Music, with a small capsule in the
/// corner that takes the same two-second press as Discover to go back to the video player.
struct MusicOnlyView: View {
    @AppStorage("encounterMusicMode") private var musicMode = true
    @State private var choosingPlayer = false

    var body: some View {
        MusicView()
            .overlay(alignment: .bottomTrailing) {
                Button {} label: {
                    Image(systemName: "music.note")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(Brand.accent)
                        .frame(width: 52, height: 52)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay { Circle().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.6) }
                }
                .buttonStyle(.plain)
                .simultaneousGesture(LongPressGesture(minimumDuration: 2).onEnded { _ in
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    choosingPlayer = true
                })
                .accessibilityLabel(L10n.text("音乐"))
                .padding(.trailing, 18).padding(.bottom, 26)
            }
            .confirmationDialog(L10n.text("切换播放器"), isPresented: $choosingPlayer, titleVisibility: .visible) {
                Button(L10n.text("影视")) { musicMode = false }
                Button(L10n.text("音乐")) { musicMode = true }
                Button(L10n.text("取消"), role: .cancel) {}
            }
    }
}
#endif
