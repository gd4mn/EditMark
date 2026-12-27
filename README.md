# EditMark

A tiny Markdown editor for macOS, written in SwiftUI.

EditMark exists mainly to be **read**: it's a small, commented codebase for
learning Swift. It opens one Markdown file per window, lets you edit it as
plain text, and helps with exactly three kinds of formatting:

| Format    | Shortcut | Markdown        |
|-----------|----------|-----------------|
| Bold      | ⌘B       | `**text**`      |
| Italic    | ⌘I       | `*text*`        |
| Underline | ⌘U       | `<u>text</u>`   |

Markdown has no underline of its own, so EditMark uses the HTML `<u>` tag,
which other Markdown apps understand.

## Entries lists

EditMark can keep a list of links in a folder's `README.md`, for a folder of
dated entries such as a blog. Put this line in the README:

```markdown
<!-- editmark:entries -->
```

Each time a file in that folder is saved for the first time (or opened, or
renamed), EditMark adds a link to it just below that line, newest first. The
link opens the file's raw text on GitHub. **File ▸ Rebuild Entries List**
rewrites the whole list from the folder's Markdown files, for example after
the README was erased. It refuses to replace a README that has other content
but no marker.

## Reading order

1. `EditMark/EditMarkApp.swift`: where the app starts.
2. `EditMark/MarkdownDocument.swift`: how a `.md` file is read and saved.
3. `EditMark/EditorView.swift`: the window's contents and toolbar.
4. `EditMark/FormatCommands.swift`: the Format menu and its shortcuts.
5. `EditMark/Formatting.swift`: the logic that adds and removes markers.
6. `EditMark/EntriesList.swift` and `EntriesCommands.swift`: the README entries list.
7. `EditMarkTests/`: tests, written with Swift Testing.

## Building

Open `EditMark.xcodeproj` in Xcode 27 or later and press ⌘R. You can also
build and test it from the command line:

```sh
xcodebuild -project EditMark.xcodeproj -scheme EditMark -destination 'platform=macOS' test
```

It needs macOS 26 or later and no third-party packages.
