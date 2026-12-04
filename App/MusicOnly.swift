#if os(iOS)
import SwiftUI
import TVCore

/// The music player on its own (Encounter): the app in music mode shows only Music, with a small capsule in the
/// corner that takes the same two-second press as Discover to go back to the video player.
struct MusicOnlyView: View {
    @AppStorage("encounterMusicMode") private var musicMode = true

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
                .simultaneousGesture(LongPressGesture(minimumDuration: 1).onEnded { _ in
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    PlayerMenuState.shared.open()
                })
                .accessibilityLabel(L10n.text("音乐"))
                .padding(.trailing, 18).padding(.bottom, 26)
            }
            .overlay {
                if PlayerMenuState.shared.isOpen {
                    PlayerMenuOverlay()
                        .animation(.easeInOut(duration: 0.22), value: PlayerMenuState.shared.isOpen)
                }
            }
            .overlay {
                if let notice = SharedImport.shared.notice { SharedImportCard(notice: notice) }
            }    }
}
#endif
