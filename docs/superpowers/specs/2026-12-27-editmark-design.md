# EditMark — design

Date: 2026-12-27 · Status: approved

## Intent

A small macOS app whose main purpose is to be **read**: its owner wants to
look at its source code to start learning Swift. It is for personal use only.
Readable, idiomatic code matters more than features.

## What it does

- Opens one Markdown file per window, edits it as **raw text** (markers
  visible), and saves it.
- The only formatting it knows:
  - Bold — `**text**`
  - Italic — `*text*`
  - Underline — `<u>text</u>` (Markdown has no underline of its own; the HTML
    tag keeps the file readable in other Markdown apps)
- Bold, Italic and Underline commands in the toolbar and the Format menu,
  with ⌘B, ⌘I and ⌘U.

## Goals / non-goals

- Goals: small, readable code; short comments explaining each Swift idea where
  it first appears; a few tests showing how Swift Testing works.
- Non-goals: preview, any other Markdown features, iPhone/iPad, App Store
  setup, extra libraries.
- Anti-goal: clever or heavily abstracted code that is hard for a Swift
  beginner to follow.

## Approaches considered

1. **SwiftUI `DocumentGroup` app** (picked). macOS supplies New, Open, Save,
   recent files, tabs and undo, so the whole app is a handful of small files
   that teach the core of Swift and SwiftUI.
2. Hand-built file handling (own open/save panels, dirty tracking). More code,
   but mostly plumbing real Swift apps don't write — a worse first look at the
   language.

Raw-text editing was chosen over word-processor-style (WYSIWYG) editing:
less code, simpler to follow.

## Structure

- `EditMarkApp.swift` — `@main` entry point with a `DocumentGroup`.
- `MarkdownDocument.swift` — a `FileDocument` that reads/writes `.md` files.
- `EditorView.swift` — `TextEditor` bound to the document text and selection,
  plus the toolbar and menu commands.
- `Formatting.swift` — pure logic that wraps or unwraps the selection in
  markers.
- `EditMarkTests` — Swift Testing tests for `Formatting.swift`.

## Builder's calls (approved with the design)

- A formatting command on text already wrapped in that marker removes the
  marker (toggle).
- With nothing selected, a command inserts an empty pair of markers with the
  cursor between them.
- `xcodegen` is not installed, so the Xcode project file is written by hand
  (folder-synchronized groups); it opens in Xcode like any normal project.
- Target: macOS 26 or later, current Xcode (27.3).

## Publishing

The owner wants the repository public on GitHub. It gets a short README and
an Xcode-friendly `.gitignore`. The public repo is created only after the
owner confirms, at the first commit.
