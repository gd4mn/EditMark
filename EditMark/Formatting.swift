// The formatting logic: adding and removing Markdown markers around the
// selected text. Nothing in this file knows about windows or buttons, which
// is what makes it easy to test (see FormattingTests.swift).

// An `enum` (enumeration) is a type with a fixed list of possible values.
// `CaseIterable` gives us `Marker.allCases`, a list of all of them, which the
// toolbar and menu use to make one button per marker.
enum Marker: CaseIterable {
    case bold
    case italic
    case underline

    // A `switch` must handle every case of the enum, so if a fourth marker is
    // ever added, the compiler points at every place that needs updating.
    // Each branch here is a single expression, so it is the result.
    var opening: String {
        switch self {
        case .bold: "**"
        case .italic: "*"
        case .underline: "<u>"
        }
    }

    var closing: String {
        switch self {
        case .bold: "**"
        case .italic: "*"
        case .underline: "</u>"
        }
    }

    /// The name shown on buttons and in the Format menu.
    var title: String {
        switch self {
        case .bold: "Bold"
        case .italic: "Italic"
        case .underline: "Underline"
        }
    }
}

/// The result of a formatting command: the new text, and what should be
/// selected in it afterwards.
struct Edit {
    var text: String

    /// A `Range<String.Index>` is a span of a string, from one position up to
    /// (but not including) another. Swift strings are indexed by
    /// `String.Index` rather than by Int, because one visible character (like
    /// 👋🏽) can take several bytes, and an Int position would hide that cost.
    var selection: Range<String.Index>
}

/// Adds `marker` around the selection, or removes it if the selection is
/// already formatted that way. Toggling twice gives back the original text.
///
/// - The markers may be just outside the selection (`**word**` with `word`
///   selected) or part of it (`**word**` all selected).
/// - With an empty selection (just a cursor), an empty pair of markers is
///   inserted with the cursor between them.
func toggle(_ marker: Marker, in text: String, selection: Range<String.Index>) -> Edit {
    // Keep the selection inside the text. Right after an undo the editor can
    // briefly report a selection made for a longer text, and using it as is
    // would crash. `clamped(to:)` trims a range to fit inside another.
    let selection = selection.clamped(to: text.startIndex..<text.endIndex)
    let selected = text[selection]

    // Case 1: the selection includes the markers, as in `**word**`.
    // `if a, b, c { }` runs only when all three conditions are true.
    if selected.count >= marker.opening.count + marker.closing.count,
       selected.hasPrefix(marker.opening),
       selected.hasSuffix(marker.closing) {
        let innerStart = text.index(selection.lowerBound, offsetBy: marker.opening.count)
        let innerEnd = text.index(selection.upperBound, offsetBy: -marker.closing.count)
        if isFormatted(text, innerStart..<innerEnd, with: marker) {
            return unwrap(text, innerStart..<innerEnd, from: marker)
        }
    }

    // Case 2: the markers are just outside the selection.
    if isFormatted(text, selection, with: marker) {
        return unwrap(text, selection, from: marker)
    }

    // Otherwise: add the markers.
    return replace(selection, in: text, before: marker.opening, middle: selected, after: marker.closing)
}

// MARK: - Helpers
// `private` keeps these functions to this file: they're details of toggle().

/// Is the text in `range` surrounded by `marker`?
private func isFormatted(_ text: String, _ range: Range<String.Index>, with marker: Marker) -> Bool {
    switch marker {
    case .underline:
        // `text[..<i]` is everything before i; `text[i...]` is i to the end.
        return text[..<range.lowerBound].hasSuffix(marker.opening)
            && text[range.upperBound...].hasPrefix(marker.closing)

    case .bold, .italic:
        // Bold and italic both use `*`, so they need care: `**word**` is bold,
        // not italic with extra stars, and `***word***` is both.
        let starsBefore = text[..<range.lowerBound].reversed().prefix(while: { $0 == "*" }).count
        let starsAfter = text[range.upperBound...].prefix(while: { $0 == "*" }).count

        // There must be enough stars outside the range to remove.
        guard starsBefore >= marker.opening.count, starsAfter >= marker.closing.count else {
            return false
        }
        if marker == .bold {
            return true
        }

        // Italic: count the whole run of stars on each side, including any at
        // the edges of the range itself. One star (or three, bold + italic)
        // means italic; two means bold only.
        let selected = text[range]
        let runBefore = starsBefore + selected.prefix(while: { $0 == "*" }).count
        let runAfter = starsAfter + selected.reversed().prefix(while: { $0 == "*" }).count
        return runBefore % 2 == 1 && runAfter % 2 == 1
    }
}

/// Removes `marker` from just outside `range`, keeping the same text selected.
private func unwrap(_ text: String, _ range: Range<String.Index>, from marker: Marker) -> Edit {
    let start = text.index(range.lowerBound, offsetBy: -marker.opening.count)
    let end = text.index(range.upperBound, offsetBy: marker.closing.count)
    return replace(start..<end, in: text, before: "", middle: text[range], after: "")
}

/// Replaces `range` with `before + middle + after`, and selects `middle`.
private func replace(_ range: Range<String.Index>, in text: String,
                     before: String, middle: Substring, after: String) -> Edit {
    let head = text[..<range.lowerBound]
    let tail = text[range.upperBound...]
    // `+` joins strings, but both sides must be the same type. `head`,
    // `middle` and `tail` are Substrings (views into another string), so
    // String(...) turns them into Strings first.
    let newText = String(head) + before + String(middle) + after + String(tail)

    // Indices from the old text don't work in the new one, so we find the
    // selection again by counting from the start. We count UTF-8 bytes
    // (`.utf8`), not characters: joining strings can merge two characters
    // into one (🇺 + 🇸 becomes the single flag 🇺🇸), which would throw a
    // character count off, but the bytes stay exactly the same.
    let selectionStart = newText.utf8.index(newText.startIndex, offsetBy: head.utf8.count + before.utf8.count)
    let selectionEnd = newText.utf8.index(selectionStart, offsetBy: middle.utf8.count)
    return Edit(text: newText, selection: selectionStart..<selectionEnd)
}
