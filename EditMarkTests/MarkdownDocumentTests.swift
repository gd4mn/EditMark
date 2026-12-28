// Tests for MarkdownDocument, written with Swift Testing.
//
// `import Testing` brings in the `@Test` attribute and the `#expect` macro.
// `@testable import EditMark` lets the tests see the app's internal types,
// which would otherwise be hidden from code outside the app.
import Foundation
import Testing
@testable import EditMark

// A `struct` groups related tests. Swift Testing makes a fresh copy for each
// test, so tests can't affect each other.
struct MarkdownDocumentTests {

    // `@Test` marks a function as a test. The string is the name shown in
    // Xcode's test navigator.
    @Test("Reads UTF-8 text, accents and all")
    func decodesUTF8() throws {
        // `try` is needed because `decode` can throw an error. If it does,
        // the test fails, because the function itself is marked `throws`.
        let text = try MarkdownDocument.decode(Data("café **b**".utf8))
        #expect(text == "café **b**")
    }

    @Test("Refuses bytes that aren't UTF-8")
    func rejectsNonUTF8() {
        // These three bytes are not valid UTF-8, so decoding must throw.
        #expect(throws: CocoaError.self) {
            try MarkdownDocument.decode(Data([0xFF, 0xFE, 0xFD]))
        }
    }

    @Test("Saving adds a newline at the end")
    func encodeAddsFinalNewline() {
        #expect(MarkdownDocument.encode("Hello **you**") == Data("Hello **you**\n".utf8))
    }

    @Test("Saving doesn't add a second newline")
    func encodeKeepsExistingNewline() {
        #expect(MarkdownDocument.encode("Hello\n") == Data("Hello\n".utf8))
    }

    @Test("An empty document saves as an empty file")
    func encodeEmpty() {
        #expect(MarkdownDocument.encode("") == Data())
    }

    @Test("A new document is named after the date and time, to the minute")
    func defaultFileName() {
        // 2026-03-04 05:06:59 UTC. Single-digit parts get a leading zero,
        // and the seconds are left out.
        let date = Date(timeIntervalSince1970: 1_772_600_819)
        let name = MarkdownDocument.defaultFileName(for: date, in: TimeZone(identifier: "UTC")!)
        #expect(name == "2026-03-04-05-06.md")
    }
}
