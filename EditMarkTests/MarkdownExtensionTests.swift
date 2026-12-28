// Tests for URL.withMarkdownExtension, which gives saved files their .md.
import Foundation
import Testing
@testable import EditMark

struct MarkdownExtensionTests {

    // `arguments:` runs the test once per value.
    @Test("Adds .md to a name without it", arguments: [
        ("notes", "notes.md"),
        ("notes.v2", "notes.v2.md"),
        ("notes.txt", "notes.txt.md"),
        ("2026-12-28-14-05", "2026-12-28-14-05.md"),
    ])
    func addsExtension(name: String, expected: String) {
        let url = URL(filePath: "/tmp/entries").appending(path: name)
        #expect(url.withMarkdownExtension.lastPathComponent == expected)
        #expect(url.withMarkdownExtension.deletingLastPathComponent().path == "/tmp/entries")
    }

    @Test("Leaves .md and .markdown alone", arguments: [
        "notes.md", "notes.MD", "notes.markdown", "notes.Markdown",
    ])
    func keepsExtension(name: String) {
        let url = URL(filePath: "/tmp/entries").appending(path: name)
        #expect(url.withMarkdownExtension == url)
    }
}
