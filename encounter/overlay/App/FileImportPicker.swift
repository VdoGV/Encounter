#if os(iOS)
import SwiftUI
import UniformTypeIdentifiers
import TVCore

/// The system file browser, opened as a copy. Encounter's own import used the SwiftUI `fileImporter`, which inside a
/// sheet closed as soon as it opened on some devices; a `UIDocumentPickerViewController` with `asCopy` hands the file
/// over already in the app's temporary folder, so nothing has to be unlocked with a security scope afterwards.
struct FileImportPicker: UIViewControllerRepresentable {
    let onPick: (URL) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
        picker.allowsMultipleSelection = false
        picker.shouldShowFileExtensions = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let parent: FileImportPicker
        init(_ parent: FileImportPicker) { self.parent = parent }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { parent.onCancel(); return }
            parent.onPick(url)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.onCancel()
        }
    }
}

/// Asks the root view to open the picker, so it is presented from the window rather than from whatever sheet the
/// viewer happened to be in — where one picker already failed to stay up.
@MainActor @Observable final class RootFileImport {
    /// Who asked for the picker, so the root view can route the picked file back to the right feature.
    enum Purpose {
        case subscription
        case badgePack
    }
    static let shared = RootFileImport()
    /// The root view watches this and opens the picker itself; a flag rather than a stored closure, which would
    /// keep the whole root view alive for as long as the app runs.
    var isPresented = false
    var purpose: Purpose = .subscription
    func present(_ purpose: Purpose = .subscription) {
        self.purpose = purpose
        isPresented = true
    }
    func finish() { isPresented = false }
}
#endif
