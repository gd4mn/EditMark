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

    // `@State` is data the view owns itself. SwiftUI keeps it alive between
    // rebuilds of `body`. Here it is the selection (or cursor) in the editor.
    // The `?` makes it optional: it is nil while the editor hasn't reported
    // a selection yet.
    @State private var selection: TextSelection?

    var body: some View {
        // `$document.text` and `$selection` are bindings, so the editor can
        // both show these values and change them as the user types.
        TextEditor(text: $document.text, selection: $selection)
            .font(.body.monospaced())
            // A toolbar with one button per marker. `ForEach` repeats its
            // content for each value in a list, here every Marker.
            .toolbar {
                ForEach(Marker.allCases, id: \.self) { marker in
                    Button(marker.title, systemImage: marker.symbolName) {
                        apply(marker)
                    }
                }
            }
            // Makes `apply` available to the Format menu (FormatCommands.swift)
            // while this window is the active one.
            .focusedSceneValue(\.formatAction, apply)
    }

    /// Toggles `marker` around the current selection.
    func apply(_ marker: Marker) {
        // Work out the selected range. `if case` checks which form an enum
        // value has, and pulls out the value inside it.
        let range: Range<String.Index>
        if case .selection(let selected) = selection?.indices {
            range = selected
        } else if selection == nil {
            // Nothing selected yet: act at the end of the text.
            range = document.text.endIndex..<document.text.endIndex
        } else {
            // Several separate ranges selected at once: not supported.
            return
        }

        let edit = toggle(marker, in: document.text, selection: range)
        document.text = edit.text
        selection = TextSelection(range: edit.selection)
    }
}

extension Marker {
    /// The SF Symbol (Apple's icon set) shown on the toolbar button.
    var symbolName: String {
        switch self {
        case .bold: "bold"
        case .italic: "italic"
        case .underline: "underline"
        }
    }
}
