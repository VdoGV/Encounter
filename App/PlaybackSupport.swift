import AVFoundation
import MediaPlayer
import SwiftUI
import UIKit

/// Keeps the app running briefly in the background while the assistant or a player finishes its work.
@MainActor final class BackgroundGrace {
    #if !os(macOS)
    private let name: String
    private var task: UIBackgroundTaskIdentifier = .invalid
    init(name: String) { self.name = name }
    func hold() {
        guard task == .invalid else { return }
        task = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
            MainActor.assumeIsolated { self?.release() }
        }
    }
    func release() {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }
    #else
    init(name: String) {}
    func hold() {}
    func release() {}
    #endif
}

/// System volume control used by the player, kept while the music module itself is gone.
struct MusicVolumeSlider: View {
    @State private var level = Double(AVAudioSession.sharedInstance().outputVolume)
    @State private var dragging = false
    @State private var system = SystemSlider()

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "speaker.fill")
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.22))
                    Capsule().fill(.white.opacity(dragging ? 1 : 0.78)).frame(width: max(0, proxy.size.width * level))
                }
                .frame(height: dragging ? 12 : 7)
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        dragging = true
                        level = min(1, max(0, value.location.x / proxy.size.width))
                        system.set(level)
                    }
                    .onEnded { _ in dragging = false })
                .animation(.easeOut(duration: 0.15), value: dragging)
            }
            .frame(height: 22)
            Image(systemName: "speaker.wave.3.fill")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(height: 40)
        .background { HiddenVolumeView(system: system).frame(width: 1, height: 1).opacity(0.01) }
        .onReceive(AVAudioSession.sharedInstance().publisher(for: \.outputVolume)) { volume in
            if !dragging { withAnimation(.easeOut(duration: 0.15)) { level = Double(volume) } }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.text("Volume"))
        .accessibilityValue(Text(level, format: .percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction { direction in
            level = min(1, max(0, level + (direction == .increment ? 0.0625 : -0.0625)))
            system.set(level)
        }
    }

    @MainActor final class SystemSlider {
        weak var slider: UISlider?
        func set(_ value: Double) { slider?.setValue(Float(value), animated: false); slider?.sendActions(for: .valueChanged) }
    }

    struct HiddenVolumeView: UIViewRepresentable {
        let system: SystemSlider
        func makeUIView(context: Context) -> MPVolumeView {
            let view = MPVolumeView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
            view.setVolumeThumbImage(UIImage(), for: .normal)
            system.slider = view.subviews.compactMap { $0 as? UISlider }.first
            return view
        }
        func updateUIView(_ view: MPVolumeView, context: Context) {
            if system.slider == nil { system.slider = view.subviews.compactMap { $0 as? UISlider }.first }
        }
    }
}
