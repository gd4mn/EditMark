// The Save As button: saves the front window's document in one click,
// naming a new one after the current date and time.
import AppKit
import UniformTypeIdentifiers

// AppKit is the older framework that SwiftUI on the Mac is built on. A
// DocumentGroup window is backed by an AppKit `NSDocument`, which can save
// itself to a given file. That is what lets us skip the save panel.
enum QuickSave {

    /// The folder new documents are saved in, kept between launches in the
    /// app's preferences (`UserDefaults`). Nil until the first quick save.
    static var folder: URL? {
        get { UserDefaults.standard.url(forKey: "QuickSaveFolder") }
        set { UserDefaults.standard.set(newValue, forKey: "QuickSaveFolder") }
    }

    /// Saves the document in the front window. A saved document keeps its
    /// name. A new one is named after the current minute and saved in
    /// `folder`; the first time, a save panel asks where that folder is.
    /// `onError` receives a message to show if saving fails.
    ///
    /// `@MainActor` means this runs on the main thread, as all user-interface
    /// code must. `@escaping` means `onError` may be called later, after
    /// this function has returned.
    @MainActor
    static func save(onError: @escaping (String) -> Void) {
        guard let window = NSApp.keyWindow,
              let document = NSDocumentController.shared.document(for: window)
        else { return }

        // Already saved somewhere: an ordinary save, under the same name.
        if document.fileURL != nil {
            document.save(nil)
            return
        }

        let name = MarkdownDocument.defaultFileName(for: .now)

        // A folder we know, which still exists: save there without asking.
        var isFolder: ObjCBool = false
        if let folder,
           FileManager.default.fileExists(atPath: folder.path, isDirectory: &isFolder),
           isFolder.boolValue {
            let url = folder.appending(path: name)
            // Never overwrite: two new entries saved in the same minute
            // would otherwise get the same name.
            if FileManager.default.fileExists(atPath: url.path) {
                onError("\(name) already exists in \(folder.lastPathComponent). Wait a minute, or use File ▸ Save As.")
                return
            }
            write(document, to: url, onError: onError)
            return
        }

        // No folder yet: ask once, with the name already filled in.
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.allowedContentTypes = [.markdown]
        panel.message = "Choose the folder for your entries. After this, Save As saves there without asking."
        panel.beginSheetModal(for: window) { response in
            guard response == .OK, let url = panel.url else { return }
            folder = url.deletingLastPathComponent()
            write(document, to: url, onError: onError)
        }
    }

    /// Saves `document` as the file at `url`, which then becomes its file,
    /// just as with File ▸ Save As.
    @MainActor
    private static func write(_ document: NSDocument, to url: URL, onError: @escaping (String) -> Void) {
        let type = document.fileType ?? UTType.markdown.identifier
        document.save(to: url, ofType: type, for: .saveAsOperation) { error in
            if let error { onError(error.localizedDescription) }
        }
    }
}
