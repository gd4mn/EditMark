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

EditMark can keep a list of links in a folder's `index.html`, for a folder of
dated entries such as a blog. Design the page however you like, and put this
line inside a list (`<ul>`) where the entries should go:

```html
<ul>
  <!-- editmark:entries -->
</ul>
```

Each time a file in that folder is saved for the first time (or opened, or
renamed), EditMark adds `<li><a href="name.md">name.md</a></li>` just below
that line, newest first. On a web server a `.md` file is served as plain
text, so the link opens the raw text.

**File ▸ Rebuild Entries List** replaces just the `<li>` lines below the
marker with a fresh list of the folder's Markdown files, and leaves the rest
of your design alone. If `index.html` is missing or empty, it makes a plain
page with the list. It refuses to touch a page that has no marker.

## Reading order

1. `EditMark/EditMarkApp.swift`: where the app starts.
2. `EditMark/MarkdownDocument.swift`: how a `.md` file is read and saved.
3. `EditMark/EditorView.swift`: the window's layout (see `resources/ui-layout.png`):
   the logo and B/I/U buttons, the editor, and the Save As button.
   `EditMark/Theme.swift` holds the website's fonts (Jost, Courier Prime,
   bundled in `EditMark/Fonts/`) and colours; `EditMark/QuickSave.swift` is
   the one-click save, which names a new file after the current minute.
4. `EditMark/FormatCommands.swift`: the Format menu and its shortcuts.
5. `EditMark/Formatting.swift`: the logic that adds and removes markers.
6. `EditMark/EntriesList.swift` and `EntriesCommands.swift`: the index.html entries list.
7. `EditMarkTests/`: tests, written with Swift Testing.

## Building

Open `EditMark.xcodeproj` in Xcode 27 or later and press ⌘R. You can also
build and test it from the command line:

```sh
xcodebuild -project EditMark.xcodeproj -scheme EditMark -destination 'platform=macOS' test
```

It needs macOS 26 or later, and the Notification Library checked out beside
it (`../NotificationLibrary`), whose Swift package it uses for the testing sign.

## Testing sign

When Claude tests EditMark, it starts it with the red "Claudette testing" sign
in the header, so you know to keep your hands off that window:

```sh
open build/Build/Products/Debug/EditMark.app --args --claudette
```
