// The Format menu: Bold, Italic and Underline, with ⌘B, ⌘I and ⌘U.
import SwiftUI

// A "focused value" lets a menu talk to whichever window is active. The
// editor publishes its `apply` function under this name, and the menu reads
// it back. `@Entry` declares the new name, along with its type: an optional
// function that takes a Marker and returns nothing (`Void`).
extension FocusedValues {
    @Entry var formatAction: ((Marker) -> Void)?
}

// `Commands` is to menus what `View` is to windows.
struct FormatCommands: Commands {

    // `@FocusedValue` reads the active window's `formatAction`. It is nil
    // when no document window is active.
    @FocusedValue(\.formatAction) private var formatAction

    var body: some Commands {
        // Put our commands in place of the standard text-formatting items of
        // the Format menu, which are meant for rich text, not Markdown.
        CommandGroup(replacing: .textFormatting) {
            ForEach(Marker.allCases, id: \.self) { marker in
                Button(marker.title) {
                    // `?(marker)` calls the function only if it isn't nil.
                    formatAction?(marker)
                }
                .keyboardShortcut(marker.shortcutKey)
                .disabled(formatAction == nil)
            }
        }
    }
}

extension Marker {
    /// The key that, with ⌘, applies this marker.
    var shortcutKey: KeyEquivalent {
        switch self {
        case .bold: "b"
        case .italic: "i"
        case .underline: "u"
        }
    }
}
