// Tests for EntriesList: the list of links that EditMark keeps in a folder's
// index.html.
import Foundation
import Testing
@testable import EditMark

struct EntriesListTests {

    let marker = EntriesList.marker

    // MARK: Building the text

    @Test func lineLinksToFile() {
        #expect(EntriesList.line(for: "2026-12-27-15-30.md")
                == #"<li><a href="2026-12-27-15-30.md">2026-12-27-15-30.md</a></li>"#)
    }

    @Test func lineEncodesSpacesInLinkAndEscapesName() {
        #expect(EntriesList.line(for: "Tom & Jerry.md")
                == #"<li><a href="Tom%20&amp;%20Jerry.md">Tom &amp; Jerry.md</a></li>"#)
    }

    @Test func addingPutsNewestJustBelowMarkerWithSameIndent() {
        let page = """
            <ul>
              \(marker)
              \(EntriesList.line(for: "old.md"))
            </ul>

            """
        #expect(EntriesList.adding("new.md", to: page) == """
            <ul>
              \(marker)
              \(EntriesList.line(for: "new.md"))
              \(EntriesList.line(for: "old.md"))
            </ul>

            """)
    }

    @Test func addingWithoutMarkerChangesNothing() {
        #expect(EntriesList.adding("new.md", to: "<p>My page</p>\n") == nil)
    }

    @Test func addingAlreadyListedChangesNothing() {
        let page = "\(marker)\n\(EntriesList.line(for: "new.md"))\n"
        #expect(EntriesList.adding("new.md", to: page) == nil)
    }

    // Names are sorted in reverse, so date names come newest first. Letters
    // sort after digits, so a name that isn't a date ends up on top.
    @Test func rebuiltReplacesOnlyTheListAndKeepsTheDesign() throws {
        let page = """
            <h1>My blog</h1>
            <ul class="fancy">
              \(marker)
              \(EntriesList.line(for: "deleted.md"))
            </ul>
            <footer>bye</footer>

            """
        let names = ["2026-12-26-09-00.md", "README.md", "2026-12-27-15-30.md", "photo.png", "a.markdown", "index.html"]
        #expect(try EntriesList.rebuilt(page, from: names) == """
            <h1>My blog</h1>
            <ul class="fancy">
              \(marker)
              \(EntriesList.line(for: "a.markdown"))
              \(EntriesList.line(for: "2026-12-27-15-30.md"))
              \(EntriesList.line(for: "2026-12-26-09-00.md"))
            </ul>
            <footer>bye</footer>

            """)
    }

    @Test func rebuiltWithNoPageMakesPlainPage() throws {
        let page = try EntriesList.rebuilt(nil, from: ["a.md"])
        #expect(page.hasPrefix("<!DOCTYPE html>"))
        #expect(page.contains(marker))
        #expect(page.contains(EntriesList.line(for: "a.md")))
    }

    @Test func rebuiltWithBlankPageMakesPlainPage() throws {
        #expect(try EntriesList.rebuilt(" \n", from: ["a.md"]) == EntriesList.rebuilt(nil, from: ["a.md"]))
    }

    @Test func rebuiltRefusesPageWithoutMarker() {
        #expect(throws: EntriesList.RebuildError.notAnEntriesList) {
            try EntriesList.rebuilt("<p>Someone's page</p>\n", from: ["a.md"])
        }
    }

    // MARK: Reading and writing real files

    /// Makes a new, empty folder for one test, and returns its URL.
    private func makeFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: "EditMarkTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func read(_ url: URL) throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }

    private func write(_ text: String, to url: URL) throws {
        try text.write(to: url, atomically: true, encoding: .utf8)
    }

    @Test func savingAddsToMarkedPage() throws {
        let folder = try makeFolder()
        let index = folder.appending(path: "index.html")
        try write("<ul>\n\(marker)\n</ul>\n", to: index)

        try EntriesList.add(folder.appending(path: "2026-12-27-15-30.md"))

        #expect(try read(index) == "<ul>\n\(marker)\n\(EntriesList.line(for: "2026-12-27-15-30.md"))\n</ul>\n")
    }

    @Test func savingLeavesUnmarkedPageAlone() throws {
        let folder = try makeFolder()
        let index = folder.appending(path: "index.html")
        try write("<p>Project</p>\n", to: index)

        try EntriesList.add(folder.appending(path: "notes.md"))

        #expect(try read(index) == "<p>Project</p>\n")
    }

    @Test func savingWithNoPageCreatesNothing() throws {
        let folder = try makeFolder()
        try EntriesList.add(folder.appending(path: "notes.md"))
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "index.html").path()))
    }

    @Test func rebuildRefusesUnmarkedPageOnDisk() throws {
        let folder = try makeFolder()
        let index = folder.appending(path: "index.html")
        try write("<p>Someone's page</p>\n", to: index)
        try write("a", to: folder.appending(path: "notes.md"))

        #expect(throws: EntriesList.RebuildError.notAnEntriesList) {
            try EntriesList.rebuild(in: folder)
        }
        #expect(try read(index) == "<p>Someone's page</p>\n")
    }

    @Test func rebuildRecreatesErasedPage() throws {
        let folder = try makeFolder()
        try write("a", to: folder.appending(path: "2026-12-27-15-30.md"))
        try write("b", to: folder.appending(path: "2026-12-26-09-00.md"))

        try EntriesList.rebuild(in: folder)

        #expect(try read(folder.appending(path: "index.html")) == EntriesList.rebuilt(
            nil, from: ["2026-12-27-15-30.md", "2026-12-26-09-00.md"]))
    }
}
