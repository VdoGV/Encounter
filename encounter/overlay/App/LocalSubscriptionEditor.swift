#if os(iOS)
import SwiftUI
import TVCore

/// Writing a subscription by hand, for when a file will not come through the picker: a name, a page of code, and
/// Save — which writes the code to a temporary file and hands it to the same importer a shared file goes through,
/// so whatever it contains (TVBox JSON, an M3U list, a spider script) is recognised the same way.
struct LocalSubscriptionEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = "vod-local.json"
    @State private var code = LocalSubscriptionEditor.template
    @State private var error: String?
    @State private var saving = false

    static let template = """
    {
      "title": "本地 VOD 订阅",
      "sites": [
        {
          "key": "example",
          "name": "示例资源站",
          "type": 1,
          "api": "https://example.com/api.php/provide/vod",
          "searchable": 1,
          "quickSearch": 1
        }
      ]
    }
    """

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "doc.text")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                TextField(L10n.text("文件名"), text: $name)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.done)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18).padding(.vertical, 10)
            Rectangle().fill(Color.primary.opacity(0.07)).frame(height: 0.7)
            TextEditor(text: $code)
                .font(.system(size: 14, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 14).padding(.top, 6)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .overlay(alignment: .topLeading) {
                    if code.isEmpty {
                        Text(L10n.text("在这里写入订阅代码"))
                            .font(.system(size: 14, design: .monospaced))
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 19).padding(.top, 14)
                            .allowsHitTesting(false)
                    }
                }
            if let error {
                Text(error)
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.amber)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Color.primary.opacity(0.04))
            }
        }
        .navigationTitle(L10n.text("本地订阅"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                if saving { ProgressView() }
                else { Button(L10n.text("保存")) { save() }.fontWeight(.semibold) }
            }
        }
    }

    private func save() {
        let text = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { error = L10n.text("先写入订阅代码。"); return }
        error = nil
        saving = true
        Task {
            defer { saving = false }
            // Drafts are only a way in: the importer copies what it needs, so last time's files can go.
            try? FileManager.default.removeItem(at: .temporaryDirectory.appending(path: "LocalDrafts", directoryHint: .isDirectory))
            let folder = URL.temporaryDirectory.appending(path: "LocalDrafts/" + UUID().uuidString, directoryHint: .isDirectory)
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let file = folder.appending(path: fileName(for: text))
                try text.write(to: file, atomically: true, encoding: .utf8)
                await store.importSubscriptionFile(file)
                if let failure = store.importError {
                    error = failure
                } else {
                    dismiss()
                }
            } catch {
                self.error = L10n.text("写入失败：%@", error.localizedDescription)
            }
        }
    }

    /// Named after what the code looks like, so the importer reads the right kind of file.
    private func fileName(for text: String) -> String {
        let typed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !typed.isEmpty, (typed as NSString).pathExtension.isEmpty == false { return typed }
        let base = typed.isEmpty ? "local-subscription" : typed
        if text.hasPrefix("{") || text.hasPrefix("[") { return base + ".json" }
        if text.uppercased().hasPrefix("#EXTM3U") { return base + ".m3u" }
        if text.contains("py_") || text.hasPrefix("import ") { return base + ".py" }
        return base + ".js"
    }
}
#endif
