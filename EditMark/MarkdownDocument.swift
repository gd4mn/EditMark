// The document: what one EditMark window holds, and how it is read from and
// written to a file.
import SwiftUI
import UniformTypeIdentifiers

// `extension` adds to a type that already exists, here Apple's UTType
// (Uniform Type Identifier), which is how macOS names file types.
extension UTType {
    // `static let` makes a constant that belongs to the type itself, so it is
    // written `UTType.markdown`, or just `.markdown` where Swift already
    // knows a UTType is expected. "importedAs" means EditMark doesn't own the
    // Markdown type; it uses the one described in EditMark-Info.plist.
    static let markdown = UTType(importedAs: "net.daringfireball.markdown")
}

// A document is just a struct holding the file's text. Conforming to
// `FileDocument` is what lets DocumentGroup open and save it.
struct MarkdownDocument: FileDocument {

    // The whole file, as one String. `var` means it can change; a `let` could
    // not. The editor edits this property directly.
    var text: String

    // An initializer creates a new value. `= ""` is a default, so
    // `MarkdownDocument()` makes an empty document.
    init(text: String = "") {
        self.text = text
    }

    // FileDocument requirement: the file types this document can open.
    // `[.markdown]` is an array with one element, our UTType from above.
    static var readableContentTypes: [UTType] { [.markdown] }

    // FileDocument requirement: create a document from a file on disk.
    // `throws` means this initializer can fail by throwing an error; macOS
    // then shows the error in an alert instead of opening a window.
    init(configuration: ReadConfiguration) throws {
        // `guard ... else` checks a condition and leaves early if it fails.
        // `let data = ...` unwraps an optional: `regularFileContents` is
        // `Data?`, meaning it may be nil. It is nil when the item isn't a
        // plain file (a folder, say); an empty file gives empty Data.
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        text = try Self.decode(data)
    }

    // FileDocument requirement: turn the document back into a file.
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Self.encode(text))
    }

    // Turns the text into the bytes that get saved. Text files traditionally
    // end with a newline, and tools like Git complain when one is missing,
    // so we add it if needed. Only the saved file changes: the text in the
    // window stays exactly as typed.
    static func encode(_ text: String) -> Data {
        // `isEmpty` and `hasSuffix` are built into String. `||` means "or",
        // and `!` means "not".
        if text.isEmpty || text.hasSuffix("\n") {
            return Data(text.utf8)
        }
        return Data((text + "\n").utf8)
    }

    // The name suggested for a new document: the date and time, to the
    // minute, as in 2026-12-28-14-05.md. Such names sort in time order, which
    // suits a folder of dated entries.
    static func defaultFileName(for date: Date, in timeZone: TimeZone = .current) -> String {
        // A calendar splits a moment in time into year, month, day and so on,
        // in the given time zone. Hours come out on a 24-hour clock.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        // `String(format:)` fills each `%02d` with a number padded to two
        // digits (and `%04d` to four). The `!` unwraps each part: they are
        // optional, but always there because we asked for them above.
        return String(format: "%04d-%02d-%02d-%02d-%02d.md",
                      parts.year!, parts.month!, parts.day!, parts.hour!, parts.minute!)
    }

    // Turns the raw bytes of a file into text. It is a separate function so
    // the tests can call it without creating a real file.
    static func decode(_ data: Data) throws -> String {
        // `String(data:encoding:)` returns nil when the bytes aren't valid
        // UTF-8. Throwing here makes macOS say the file can't be opened,
        // rather than showing garbage.
        guard let text = String(data: data, encoding: .utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return text
    }
}
