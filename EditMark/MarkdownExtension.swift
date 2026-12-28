// Makes every file EditMark saves end in .md, however it was named.
//
// The Save As button already names new files "….md", but File ▸ Save As…
// and the first ⌘S go through the system save panel, where a name such as
// "notes.v2" keeps ".v2" as its extension, and the panel's "Hide extension"
// box can hide the .md in Finder. This file closes both gaps.
import AppKit

extension URL {
    /// This URL, with ".md" added unless it already ends in .md or
    /// .markdown (in any mix of capitals).
    var withMarkdownExtension: URL {
        let ext = pathExtension.lowercased()
        if ext == "md" || ext == "markdown" { return self }
        // Add to the name rather than replace the extension, so that
        // "notes.v2" becomes "notes.v2.md", not "notes.md".
        return deletingLastPathComponent().appending(path: lastPathComponent + ".md")
    }
}

// DocumentGroup makes its own NSDocument subclass, which we can't edit. So
// instead we swap two of NSDocument's methods for our own versions when the
// app starts ("method swizzling", an Objective-C runtime feature). Every
// document window then goes through our versions.
extension NSDocument {

    /// Call once, at launch (see EditMarkApp's `init`).
    static func addMarkdownExtensionOnSave() {
        swap(#selector(save(to:ofType:for:completionHandler:)),
             with: #selector(editMark_save(to:ofType:for:completionHandler:)))
        swap(#selector(prepareSavePanel(_:)),
             with: #selector(editMark_prepareSavePanel(_:)))
    }

    private static func swap(_ original: Selector, with replacement: Selector) {
        guard let a = class_getInstanceMethod(NSDocument.self, original),
              let b = class_getInstanceMethod(NSDocument.self, replacement)
        else { return }
        method_exchangeImplementations(a, b)
    }

    // Once swapped, calling `editMark_save` here runs the ORIGINAL save, and
    // anyone calling `save(to:…)` runs this. That is why it looks like it
    // calls itself.
    @objc private func editMark_save(to url: URL, ofType typeName: String,
                                     for saveOperation: NSDocument.SaveOperationType,
                                     completionHandler: @escaping (Error?) -> Void) {
        // Only a save to a new file gets a name chosen by the user. Plain
        // saves keep the file where it is, and autosaves go to macOS's own
        // hidden folder.
        let named = saveOperation == .saveAsOperation || saveOperation == .saveToOperation
        let target = named ? url.withMarkdownExtension : url
        editMark_save(to: target, ofType: typeName, for: saveOperation,
                      completionHandler: completionHandler)
    }

    @objc private func editMark_prepareSavePanel(_ panel: NSSavePanel) -> Bool {
        // Let the original set up the panel first, so it can't undo ours.
        let ok = editMark_prepareSavePanel(panel)
        // Always show the extension, and take away the box that hides it.
        panel.isExtensionHidden = false
        panel.canSelectHiddenExtension = false
        return ok
    }
}
