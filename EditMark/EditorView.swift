// The editor: what you see inside each window.
import SwiftUI
// The Notification Library (../NotificationLibrary/swift), for the testing
// sign. A Swift package is added to the project once, then imported like
// Apple's own frameworks.
import NotificationLibrary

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

    /// Where the document is saved, or nil if it never has been. A plain
    /// `let`: the DocumentGroup passes a new value whenever it changes.
    let fileURL: URL?

    /// The message to show when rebuilding the entries list fails.
    @State private var rebuildError: String?

    /// The message to show when the Save As button fails.
    @State private var saveError: String?

    var body: some View {
        // The window is laid out as in resources/ui-layout.png: a header,
        // the editor, then the Save As field. A VStack stacks its contents
        // from top to bottom; `spacing` is the gap between them, in points.
        VStack(spacing: 0) {
            header
            editor
            saveAsField
        }
        // The website's colours: ink on white paper, with the red-orange
        // accent on buttons, the cursor and selected text.
        .background(Theme.paper)
        .foregroundStyle(Theme.ink)
        .tint(Theme.accent)
        // The site has only a light look, so the window always uses it,
        // even when the Mac is in Dark Mode.
        .preferredColorScheme(.light)
        .alert("Couldn't save", isPresented: showing($saveError)) {
            Button("OK") {}
        } message: {
            Text(saveError ?? "")
        }
    }

    /// The top row: the EDITMARK logo on the left, the B, I and U buttons on
    /// the right. An HStack lays its contents out from left to right.
    private var header: some View {
        HStack {
            // A Text placed inside another with `\(...)` keeps its own
            // style, so MARK is italic and in the accent colour while EDIT
            // is not, as in the site's headings.
            Text("EDIT\(Text("MARK").italic().foregroundStyle(Theme.accent))")
                .font(Theme.display(size: 36).weight(.medium))
                .tracking(0.4)
            // A Spacer takes up all the free room, pushing the buttons right.
            // While Claude is testing the app, the red "Claudette testing"
            // sign fills that room instead, so nobody types in that window.
            if Self.testing {
                TestingSign()
                    .padding(.horizontal, 24)
            } else {
                Spacer()
            }
            // A ControlGroup draws its buttons joined together, as one
            // control. `ForEach` repeats its content for every Marker.
            ControlGroup {
                ForEach(Marker.allCases, id: \.self) { marker in
                    Button(marker.title, systemImage: marker.symbolName) {
                        apply(marker)
                    }
                    // Show only the icon; the title is still read out by
                    // VoiceOver and shown as a tooltip.
                    .labelStyle(.iconOnly)
                    .help(marker.title)
                }
            }
            .fixedSize()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
    }

    /// The editing area, with a thin line above and below it.
    private var editor: some View {
        // `$document.text` and `$selection` are bindings, so the editor can
        // both show these values and change them as the user types.
        TextEditor(text: $document.text, selection: $selection)
            // Set like an entry on the site: Courier Prime at 18 points,
            // with roomy lines (CSS line-height 1.7).
            .font(Theme.type(size: 18))
            .lineSpacing(12)
            // Hide the editor's own background and use the editing paper.
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(Theme.editorPaper)
            // `overlay` draws on top of the view: here, the site's
            // hairline border.
            .overlay {
                Rectangle().stroke(Theme.line)
            }
            // Makes `apply` available to the Format menu (FormatCommands.swift)
            // while this window is the active one.
            .focusedSceneValue(\.formatAction, apply)
            // Offer File ▸ Rebuild Entries List, only once the file is saved.
            .focusedSceneValue(\.rebuildEntriesAction, rebuildAction)
            // `.task(id:)` runs this code when the window appears, and again
            // whenever `fileURL` changes: after the first save, Save As, or a
            // rename. That is when the file needs adding to the entries list.
            .task(id: fileURL) {
                if let fileURL {
                    // `try?` ignores errors: if index.html can't be updated,
                    // saving the document itself still worked.
                    try? EntriesList.add(fileURL)
                }
            }
            // Shows `rebuildError` in an alert while it isn't nil.
            .alert("Couldn't rebuild the entries list", isPresented: showing($rebuildError)) {
                Button("OK") {}
            } message: {
                Text(rebuildError ?? "")
            }
    }

    /// The bottom row: a button showing the name the file is saved under.
    /// Clicking it saves (see QuickSave.swift).
    private var saveAsField: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Small, spaced-out capitals, like the site's labels.
            Text("Save As:")
                .font(Theme.type(size: 13))
                .textCase(.uppercase)
                .tracking(1.5)
                .foregroundStyle(Theme.muted)
            // A TimelineView rebuilds its contents on a schedule: here at the
            // start of every minute, so a new document's name keeps up with
            // the clock. `context.date` is the time of each rebuild.
            TimelineView(.everyMinute) { context in
                Button {
                    QuickSave.save { message in saveError = message }
                } label: {
                    // Saved: the file's own name. New: the current minute.
                    Text(fileURL?.lastPathComponent
                         ?? MarkdownDocument.defaultFileName(for: context.date))
                        .font(Theme.type(size: 16))
                        .frame(width: 260)
                        .padding(.vertical, 6)
                        // Makes the whole box clickable, not just the text.
                        .contentShape(Rectangle())
                        .overlay {
                            Rectangle().stroke(Theme.ink, lineWidth: 1)
                        }
                }
                .buttonStyle(.plain)
                .help(fileURL == nil ? "Save under this name" : "Save")
            }
        }
        .padding(.vertical, 12)
        // Centre the field across the whole width of the window.
        .frame(maxWidth: .infinity)
    }

    /// Whether this run shows the testing sign: started with
    /// `open EditMark.app --args --claudette`, or with `-EditMarkTesting YES`.
    /// A `static let` is worked out once, the first time it is used.
    static let testing = TestingSign.isRequested(defaultsKey: "EditMarkTesting")

    /// The rebuild command, or nil (menu item disabled) until the file has
    /// been saved somewhere.
    private var rebuildAction: (() -> Void)? {
        fileURL == nil ? nil : { rebuildEntries() }
    }

    /// A binding that is true while `error` holds a message to show. Closing
    /// the alert sets it to false, which clears the message.
    private func showing(_ error: Binding<String?>) -> Binding<Bool> {
        Binding(
            get: { error.wrappedValue != nil },
            set: { isShowing in
                if !isShowing { error.wrappedValue = nil }
            }
        )
    }

    /// Rebuilds the entries list in the index.html of this document's folder.
    func rebuildEntries() {
        guard let fileURL else { return }
        // `do`/`catch` runs code that can throw, and handles any error. Inside
        // `catch`, the error is available as `error`.
        do {
            try EntriesList.rebuild(in: fileURL.deletingLastPathComponent())
        } catch {
            rebuildError = error.localizedDescription
        }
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
