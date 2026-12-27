// The entries list: a list of links that EditMark keeps in a folder's
// index.html, newest first, one link per Markdown file in that folder.
//
// You design index.html yourself and put the marker line below inside a list
// (`<ul>`). EditMark only touches the `<li>` lines just below the marker, and
// only in a page that has the marker, so it never edits any other web page.
import Foundation

// An enum with no cases can't be created; it is just a namespace that groups
// related functions under one name: EntriesList.add(...), and so on.
enum EntriesList {

    /// The line that marks where the list goes. New entries go just below it.
    static let marker = "<!-- editmark:entries -->"

    /// The name of the page that holds the list.
    static let pageName = "index.html"

    /// Errors that rebuilding can throw. Conforming to `Error` is all it
    /// takes for a type to be throwable; `LocalizedError` lets it give the
    /// message macOS shows in an alert.
    enum RebuildError: LocalizedError {
        case notAnEntriesList

        var errorDescription: String? {
            "This folder's index.html has no entries marker, so EditMark won't change it. "
                + "Add the line \(EntriesList.marker) inside a list in it first."
        }
    }

    // MARK: Building the text (no files involved, easy to test)

    /// The list line for one file. On a web server, a .md file is served as
    /// plain text, so the link opens the file's raw text.
    static func line(for fileName: String) -> String {
        // In a link, characters such as spaces must be written as %20 and so
        // on. `?? fileName` means "or, if that gives nil, just fileName".
        let link = fileName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? fileName
        return #"<li><a href="\#(escaped(link))">\#(escaped(fileName))</a></li>"#
    }

    /// The page with `fileName` added just below the marker, or nil when
    /// nothing should change: there is no marker, or the file is listed.
    static func adding(_ fileName: String, to page: String) -> String? {
        let newLine = line(for: fileName)
        guard !page.contains(newLine) else { return nil }

        // Work on the page as an array of lines: much simpler than indices.
        var lines = page.components(separatedBy: "\n")
        // `firstIndex(where:)` gives the position of the first line for which
        // the closure returns true, or nil if there is none.
        guard let markerLine = lines.firstIndex(where: { $0.contains(marker) }) else {
            return nil
        }
        lines.insert(indent(of: lines[markerLine]) + newLine, at: markerLine + 1)
        return lines.joined(separator: "\n")
    }

    /// The page with its list replaced by one link per Markdown file among
    /// `fileNames`, keeping everything else. With no page (or a blank one),
    /// a plain new page is made. A page without the marker is refused.
    static func rebuilt(_ page: String?, from fileNames: [String]) throws -> String {
        // `filter` keeps the elements for which the closure returns true;
        // `sorted(by: >)` sorts from largest to smallest, so names that start
        // with a date come out newest first; `map` turns each name into a line.
        let entries = fileNames
            .filter(isEntry)
            .sorted(by: >)
            .map(line(for:))

        // `guard let ... , ...` checks that the page exists and isn't blank.
        guard let page, !page.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return plainPage(with: entries)
        }

        var lines = page.components(separatedBy: "\n")
        guard let markerLine = lines.firstIndex(where: { $0.contains(marker) }) else {
            throw RebuildError.notAnEntriesList
        }
        // Remove the old list: the `<li>` lines straight after the marker.
        var end = markerLine + 1
        while end < lines.count, lines[end].trimmingCharacters(in: .whitespaces).hasPrefix("<li>") {
            end += 1
        }
        let indentation = indent(of: lines[markerLine])
        lines.replaceSubrange(markerLine + 1 ..< end, with: entries.map { indentation + $0 })
        return lines.joined(separator: "\n")
    }

    /// A simple page holding just the list, for when index.html is missing.
    private static func plainPage(with entries: [String]) -> String {
        let list = entries.map { "  " + $0 }.joined(separator: "\n")
        // A multi-line string literal: the indentation of the closing """
        // is removed from every line.
        return """
            <!DOCTYPE html>
            <html lang="en">
            <head>
            <meta charset="utf-8">
            <title>Entries</title>
            </head>
            <body>
            <ul>
              \(marker)
            \(list)
            </ul>
            </body>
            </html>

            """
    }

    /// Is this file one that belongs in the list?
    private static func isEntry(_ fileName: String) -> Bool {
        let lowercased = fileName.lowercased()
        return (lowercased.hasSuffix(".md") || lowercased.hasSuffix(".markdown"))
            && lowercased != "readme.md"
    }

    /// The spaces and tabs at the start of `line`.
    private static func indent(of line: String) -> String {
        String(line.prefix(while: { $0 == " " || $0 == "\t" }))
    }

    /// `text` made safe to put inside HTML: &, < , > and " would otherwise be
    /// read as part of the page's own markup.
    private static func escaped(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    // MARK: Reading and writing files

    /// Adds the file at `fileURL` to the index.html in its folder, if that
    /// page has the marker and doesn't list the file yet.
    static func add(_ fileURL: URL) throws {
        let fileName = fileURL.lastPathComponent
        guard isEntry(fileName) else { return }

        // `deletingLastPathComponent()` turns ".../entries/note.md" into
        // ".../entries", the folder the file is in.
        let pageURL = fileURL.deletingLastPathComponent().appending(path: pageName)
        guard FileManager.default.fileExists(atPath: pageURL.path()) else { return }

        let page = try String(contentsOf: pageURL, encoding: .utf8)
        if let updated = adding(fileName, to: page) {
            try updated.write(to: pageURL, atomically: true, encoding: .utf8)
        }
    }

    /// Rebuilds the list in `folder`'s index.html from the Markdown files
    /// there, or makes a plain index.html if there is none.
    static func rebuild(in folder: URL) throws {
        let fileNames = try FileManager.default.contentsOfDirectory(atPath: folder.path())
        let pageURL = folder.appending(path: pageName)
        // `try?` turns an error into nil: if the page can't be read (it
        // doesn't exist), `page` is nil and a plain page gets made.
        let page = try? String(contentsOf: pageURL, encoding: .utf8)
        // `atomically: true` writes to a temporary file first, then swaps it
        // in, so a crash halfway can't leave a half-written page.
        try rebuilt(page, from: fileNames).write(to: pageURL, atomically: true, encoding: .utf8)
    }
}
