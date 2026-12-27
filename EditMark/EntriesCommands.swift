// The File ▸ Rebuild Entries List command.
import SwiftUI

extension FocusedValues {
    // Set by the active window once its document has been saved.
    @Entry var rebuildEntriesAction: (() -> Void)?
}

struct EntriesCommands: Commands {

    @FocusedValue(\.rebuildEntriesAction) private var rebuildEntriesAction

    var body: some Commands {
        // Place it in the File menu, just after the Save items.
        CommandGroup(after: .saveItem) {
            Button("Rebuild Entries List") {
                rebuildEntriesAction?()
            }
            .disabled(rebuildEntriesAction == nil)
        }
    }
}
