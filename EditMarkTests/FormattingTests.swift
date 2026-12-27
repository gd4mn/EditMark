// Tests for toggle(_:in:selection:), the function that adds and removes
// Markdown markers around the selected text.
import Testing
@testable import EditMark

struct FormattingTests {

    // MARK: Helpers
    // (`// MARK:` lines show up as headings in Xcode's jump bar.)

    /// Selects the first occurrence of `selected` in `text`, toggles `marker`,
    /// and returns the new text plus the text that ends up selected.
    ///
    /// `private` means only code in this struct can call it.
    private func apply(_ marker: Marker, _ text: String, selecting selected: String) -> (text: String, selected: String) {
        // `range(of:)` returns an optional range; `!` force-unwraps it. In a
        // test that's fine: if the text isn't there, the test is wrong and
        // crashing tells us so loudly.
        let range = text.range(of: selected)!
        let edit = toggle(marker, in: text, selection: range)
        return (edit.text, String(edit.text[edit.selection]))
    }

    /// Puts the cursor where `|` is in `text` (an empty selection), toggles
    /// `marker`, and returns the new text plus the cursor's position, counted
    /// in characters from the start.
    private func applyAtCursor(_ marker: Marker, _ text: String) -> (text: String, cursor: Int) {
        let bar = text.firstIndex(of: "|")!
        var plain = text
        plain.remove(at: bar)
        // Indices belong to one particular string, so after removing the bar
        // we find the same position again in `plain` by counting characters.
        let offset = text.distance(from: text.startIndex, to: bar)
        let cursor = plain.index(plain.startIndex, offsetBy: offset)
        let edit = toggle(marker, in: plain, selection: cursor..<cursor)
        #expect(edit.selection.isEmpty)
        return (edit.text, edit.text.distance(from: edit.text.startIndex, to: edit.selection.lowerBound))
    }

    // MARK: Wrapping and unwrapping

    @Test func wrapsBold() {
        #expect(apply(.bold, "a word b", selecting: "word") == ("a **word** b", "word"))
    }

    @Test func unwrapsBold() {
        #expect(apply(.bold, "a **word** b", selecting: "word") == ("a word b", "word"))
    }

    @Test func unwrapsWhenMarkersSelected() {
        #expect(apply(.bold, "a **word** b", selecting: "**word**") == ("a word b", "word"))
    }

    @Test func wrapsItalic() {
        #expect(apply(.italic, "a word b", selecting: "word") == ("a *word* b", "word"))
    }

    @Test func unwrapsItalic() {
        #expect(apply(.italic, "a *word* b", selecting: "word") == ("a word b", "word"))
    }

    @Test func wrapsUnderline() {
        #expect(apply(.underline, "a word b", selecting: "word") == ("a <u>word</u> b", "word"))
    }

    @Test func unwrapsUnderline() {
        #expect(apply(.underline, "a <u>word</u> b", selecting: "word") == ("a word b", "word"))
    }

    @Test func unwrapsUnderlineWhenTagsSelected() {
        #expect(apply(.underline, "a <u>word</u> b", selecting: "<u>word</u>") == ("a word b", "word"))
    }

    // MARK: Bold and italic share the * character

    @Test func italicOnBoldAddsItalic() {
        #expect(apply(.italic, "**word**", selecting: "word") == ("***word***", "word"))
    }

    @Test func boldOnItalicAddsBold() {
        #expect(apply(.bold, "*word*", selecting: "word") == ("***word***", "word"))
    }

    @Test func italicOffBoldItalic() {
        #expect(apply(.italic, "***word***", selecting: "word") == ("**word**", "word"))
    }

    @Test func boldOffBoldItalic() {
        #expect(apply(.bold, "***word***", selecting: "word") == ("*word*", "word"))
    }

    @Test func italicSelectedWithMarkersInsideBold() {
        // Selecting "*word*" inside "**word**" isn't italic: the stars belong
        // to bold. So italic gets added around the selection.
        #expect(apply(.italic, "**word**", selecting: "*word*") == ("***word***", "*word*"))
    }

    // MARK: Empty selection

    @Test func emptySelectionInsertsPair() {
        #expect(applyAtCursor(.bold, "ab|") == ("ab****", 4))
    }

    @Test func emptyPairRemoved() {
        #expect(applyAtCursor(.bold, "ab**|**") == ("ab", 2))
    }

    @Test func emptySelectionInsertsUnderlineTags() {
        #expect(applyAtCursor(.underline, "|") == ("<u></u>", 3))
    }

    // MARK: Text that isn't plain ASCII

    @Test func nonASCII() {
        #expect(apply(.italic, "x café 👋🏽 y", selecting: "café 👋🏽") == ("x *café 👋🏽* y", "café 👋🏽"))
    }

    @Test func unwrapThatMergesCharactersDoesNotCrash() {
        // 🇺 and 🇸 are two characters apart, but one flag (🇺🇸) once the
        // stars between them are gone.
        let text = "🇺**🇸**"
        let edit = toggle(.bold, in: text, selection: text.range(of: "🇸")!)
        #expect(edit.text == "🇺🇸")
    }

    @Test func wrapSelectionStartingWithModifierKeepsSelection() {
        // A skin-tone modifier on its own sticks to whatever comes before it.
        let text = "a 🏽 b"
        // Find the modifier by Unicode scalar: searching for it as a
        // Character doesn't work, since it isn't a whole character here.
        let start = text.unicodeScalars.firstIndex(of: "\u{1F3FD}")!
        let end = text.unicodeScalars.index(after: start)
        let edit = toggle(.italic, in: text, selection: start..<end)
        #expect(edit.text == "a *🏽* b")
        #expect(edit.text[edit.selection].unicodeScalars.elementsEqual("🏽".unicodeScalars))
    }

    @Test func selectionFromLongerTextIsClampedNotCrash() {
        // After an undo the editor may briefly hand back a selection made for
        // a longer text. toggle() must not crash on it.
        let longer = "a **word**"
        let range = longer.range(of: "word")!
        let edit = toggle(.bold, in: "a word", selection: range)
        #expect(edit.text.hasPrefix("a "))
    }

    @Test func nonASCIIUnwrap() {
        #expect(apply(.bold, "**👋🏽**", selecting: "👋🏽") == ("👋🏽", "👋🏽"))
    }
}
