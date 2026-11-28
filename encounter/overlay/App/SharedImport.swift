#if os(iOS) || os(macOS)
import SwiftUI
import TVCore

/// A subscription file handed to Encounter from Files, the share sheet or Open In. Encounter adds it straight away
/// instead of asking first; when it cannot be read or holds nothing recognisable, a card over the page says why.
@MainActor @Observable final class SharedImport {
    static let shared = SharedImport()

    struct Notice: Identifiable, Equatable {
        let id = UUID()
        var title: String
        var message: String
        var succeeded: Bool
    }

    private(set) var notice: Notice?
    private var autoDismiss: Task<Void, Never>?

    func add(_ file: OpenedSubscriptionFile, store: Store) async {
        if let failure = file.failure {
            show(Notice(title: L10n.text("无法打开这个文件"), message: failure, succeeded: false))
            return
        }
        guard let copy = file.copy else {
            show(Notice(title: L10n.text("无法读取这个文件"), message: L10n.text("文件没能复制到 App 里，可能已被移除或没有读取权限。"), succeeded: false))
            return
        }
        let before = store.subscriptions.count
        store.importError = nil
        await store.importSubscriptionFile(copy)
        if let error = store.importError {
            show(Notice(title: L10n.text("这个文件解析不了"), message: reason(for: file.name, error: error), succeeded: false))
            return
        }
        if store.subscriptions.count > before || store.documents[copy.absoluteString] != nil {
            let added = store.subscriptions.first { $0.address == copy.absoluteString }?.title
            show(Notice(title: L10n.text("订阅已添加"), message: added.map { L10n.text("“%@”已加入资源库。", $0) } ?? L10n.text("文件里的订阅已加入资源库。"), succeeded: true))
        } else {
            show(Notice(title: L10n.text("这个文件解析不了"), message: reason(for: file.name, error: nil), succeeded: false))
        }
    }

    func show(_ notice: Notice) {
        self.notice = notice
        autoDismiss?.cancel()
        guard notice.succeeded else { return }
        autoDismiss = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            self?.notice = nil
        }
    }

    func dismiss() {
        autoDismiss?.cancel()
        notice = nil
    }

    /// Why a file came back empty: named after what Encounter looks for, so the fix is obvious.
    private func reason(for name: String, error: String?) -> String {
        var lines: [String] = []
        if let error, !error.isEmpty { lines.append(error) }
        lines.append(L10n.text("「%@」里没有可添加的订阅。TVBox 订阅需要包含 sites 列表的 JSON；直播列表是 M3U 或 TXT；脚本是 .js 或 .py。", name))
        return lines.joined(separator: "\n\n")
    }
}

/// The card itself: the app's glass, centred over whatever page was showing.
struct SharedImportCard: View {
    let notice: SharedImport.Notice

    var body: some View {
        ZStack {
            Color.black.opacity(0.28)
                .ignoresSafeArea()
                .onTapGesture { SharedImport.shared.dismiss() }
            VStack(spacing: 14) {
                Image(systemName: notice.succeeded ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(notice.succeeded ? AnyShapeStyle(Brand.accent) : AnyShapeStyle(Color.orange))
                Text(notice.title)
                    .font(.system(size: 17, weight: .semibold))
                Text(notice.message)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    SharedImport.shared.dismiss()
                } label: {
                    Text(L10n.text("好"))
                        .font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Brand.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(24)
            .frame(maxWidth: 330)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.7)
            }
            .shadow(color: .black.opacity(0.22), radius: 34, y: 14)
            .padding(.horizontal, 28)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.94)))
    }
}
#endif
