// The entries list: a list of links that EditMark keeps in a folder's
// README.md, newest first, one link per Markdown file in that folder.
//
// EditMark only touches a README that contains the marker line below, so
// saving a file in some other project never edits that project's README.
import Foundation

// An enum with no cases can't be created; it is just a namespace that groups
// related functions under one name: EntriesList.add(...), and so on.
enum EntriesList {

    /// The line that marks a README as an entries list. New entries go just
    /// below it.
    static let marker = "<!-- editmark:entries -->"

    // MARK: Building the text (no files involved, easy to test)

    /// The list line for one file. The link opens the raw text on GitHub.
    static func line(for fileName: String) -> String {
        // In a link, characters such as spaces must be written as %20 and so
        // on. `?? fileName` means "or, if that gives nil, just fileName".
        let link = fileName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? fileName
        return "- [\(fileName)](\(link)?raw=true)"
    }

    /// The README with `fileName` added just below the marker, or nil when
    /// nothing should change: there is no marker, or the file is listed.
    static func adding(_ fileName: String, to readme: String) -> String? {
        let newLine = line(for: fileName)
        // `range(of:)` finds text and gives back where it is, or nil.
        guard let markerRange = readme.range(of: marker), !readme.contains(newLine) else {
            return nil
        }
        // Insert after the end of the marker's line.
        let lineEnd = readme[markerRange.upperBound...].firstIndex(of: "\n") ?? readme.endIndex
        var result = readme
        if lineEnd == readme.endIndex {
            result.append("\n" + newLine + "\n")
        } else {
            result.insert(contentsOf: newLine + "\n", at: readme.index(after: lineEnd))
        }
        return result
    }

    /// A whole new README listing the Markdown files among `fileNames`.
    static func rebuilt(from fileNames: [String]) -> String {
        // `filter` keeps the elements for which the closure returns true;
        // `sorted(by: >)` sorts from largest to smallest, so names that start
        // with a date come out newest first; `map` turns each name into a line.
        let lines = fileNames
            .filter(isEntry)
            .sorted(by: >)
            .map(line(for:))
        return ([marker] + lines).joined(separator: "\n") + "\n"
    }

    /// Is this file one that belongs in the list?
    private static func isEntry(_ fileName: String) -> Bool {
        let lowercased = fileName.lowercased()
        return (lowercased.hasSuffix(".md") || lowercased.hasSuffix(".markdown"))
            && lowercased != "readme.md"
    }

    // MARK: Reading and writing files

    /// Adds the file at `fileURL` to the README in its folder, if that README
    /// is an entries list and doesn't list it yet.
    static func add(_ fileURL: URL) throws {
        let fileName = fileURL.lastPathComponent
        guard isEntry(fileName) else { return }

        // `deletingLastPathComponent()` turns ".../entries/note.md" into
        // ".../entries", the folder the file is in.
        let readmeURL = fileURL.deletingLastPathComponent().appending(path: "README.md")
        guard FileManager.default.fileExists(atPath: readmeURL.path()) else { return }

        let readme = try String(contentsOf: readmeURL, encoding: .utf8)
        if let updated = adding(fileName, to: readme) {
            try updated.write(to: readmeURL, atomically: true, encoding: .utf8)
        }
    }

    /// Errors that rebuild(in:) can throw. Conforming to `Error` is all it
    /// takes for a type to be throwable; `LocalizedError` lets it give the
    /// message macOS shows in an alert.
    enum RebuildError: LocalizedError {
        case notAnEntriesList

        var errorDescription: String? {
            "This folder's README.md isn't an entries list, so EditMark won't replace it. "
                + "Add the line \(EntriesList.marker) to it first."
        }
    }

    /// Replaces the README in `folder` with a fresh list of every Markdown
    /// file there. Anything else that was in the README is lost, so this
    /// only runs when the README is missing, empty, or an entries list.
    static func rebuild(in folder: URL) throws {
        let fileNames = try FileManager.default.contentsOfDirectory(atPath: folder.path())
        let readmeURL = folder.appending(path: "README.md")

        // `try?` turns an error into nil: if the README can't be read (it
        // doesn't exist), `existing` is nil and there is nothing to protect.
        if let existing = try? String(contentsOf: readmeURL, encoding: .utf8),
           !existing.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !existing.contains(marker) {
            throw RebuildError.notAnEntriesList
        }

        // `atomically: true` writes to a temporary file first, then swaps it
        // in, so a crash halfway can't leave a half-written README.
        try rebuilt(from: fileNames).write(to: readmeURL, atomically: true, encoding: .utf8)
    }
}
