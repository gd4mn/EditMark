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

## Reading order

1. `EditMark/EditMarkApp.swift`: where the app starts.
2. `EditMark/MarkdownDocument.swift`: how a `.md` file is read and saved.
3. `EditMark/EditorView.swift`: the window's contents and toolbar.
4. `EditMark/FormatCommands.swift`: the Format menu and its shortcuts.
5. `EditMark/Formatting.swift`: the logic that adds and removes markers.
6. `EditMarkTests/`: tests, written with Swift Testing.

## Building

Open `EditMark.xcodeproj` in Xcode 27 or later and press ⌘R. You can also
build and test it from the command line:

```sh
xcodebuild -project EditMark.xcodeproj -scheme EditMark -destination 'platform=macOS' test
```

It needs macOS 26 or later and no third-party packages.
