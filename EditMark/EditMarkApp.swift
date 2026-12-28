// The app's entry point. Start reading here.
//
// `import SwiftUI` brings in Apple's framework for building user interfaces
// by describing them, rather than by creating and wiring up views by hand.
import SwiftUI

// `@main` tells Swift that this type is where the program starts. There is
// no `main()` function to write: SwiftUI runs the app for us.
//
// `struct EditMarkApp: App` declares a struct (a value type, like a record)
// that conforms to the `App` protocol. A protocol is a list of requirements;
// the one we must write ourselves is the `body` property below. (`App` also
// needs an `init()`, which Swift writes for us.)
@main
struct EditMarkApp: App {

    // `init()` runs once, when the app starts. Writing our own replaces the
    // one Swift would have written for us. The fonts must be registered
    // before any window uses them.
    init() {
        Theme.registerFonts()
        // Give every document its own window, never a tab, even when the
        // Mac is set to prefer tabs (System Settings ▸ Desktop & Dock).
        // NSWindow is AppKit's window class; this setting covers them all.
        NSWindow.allowsAutomaticWindowTabbing = false
        // Make every saved file end in .md (see MarkdownExtension.swift).
        NSDocument.addMarkdownExtensionOnSave()
    }

    // `var body: some Scene` is a computed property: it runs this code each
    // time SwiftUI asks for it. `some Scene` means "one specific kind of
    // Scene, which the compiler works out", so we don't have to spell out
    // its long type name.
    var body: some Scene {

        // A DocumentGroup gives us a document-based app for free: File ▸ New,
        // Open, Save, the recent-files list, window tabs, the "edited" dot
        // and undo. Each window holds one MarkdownDocument.
        //
        // The part in braces is a closure, a function without a name. SwiftUI
        // calls it to build the content of each new window, and passes it
        // `file`, which holds that window's document.
        DocumentGroup(newDocument: MarkdownDocument()) { file in
            // `file.$document` is a binding: a two-way connection to the
            // document. When the editor changes the text through it, the
            // DocumentGroup knows the document has unsaved changes.
            // `file.fileURL` is where the document is saved, or nil while it
            // has never been saved.
            EditorView(document: file.$document, fileURL: file.fileURL)
        }
        // Adds Bold, Italic and Underline to the Format menu, and
        // Rebuild Entries List to the File menu.
        .commands {
            FormatCommands()
            EntriesCommands()
        }
    }
}
