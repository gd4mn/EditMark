// The editor: what you see inside each window.
import SwiftUI

// In SwiftUI a view is a struct that conforms to `View` and describes what
// should be on screen in its `body`. SwiftUI rebuilds the body whenever the
// data it depends on changes.
struct EditorView: View {

    // `@Binding` marks a property that doesn't belong to this view: it is a
    // connection to data owned by someone else (here, the DocumentGroup).
    // Changing `document.text` changes the real document.
    @Binding var document: MarkdownDocument

    var body: some View {
        // `$document.text` is a binding to just the text, which is what
        // TextEditor needs so it can both show and change it.
        TextEditor(text: $document.text)
    }
}
