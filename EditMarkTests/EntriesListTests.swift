// Tests for EntriesList: the list of links that EditMark keeps in a folder's
// README.md.
import Foundation
import Testing
@testable import EditMark

struct EntriesListTests {

    let marker = EntriesList.marker

    // MARK: Building the text

    @Test func lineLinksToRawFile() {
        #expect(EntriesList.line(for: "2026-12-27-15-30.md")
                == "- [2026-12-27-15-30.md](2026-12-27-15-30.md?raw=true)")
    }

    @Test func lineEncodesSpacesInLink() {
        #expect(EntriesList.line(for: "my note.md") == "- [my note.md](my%20note.md?raw=true)")
    }

    @Test func addingPutsNewestJustBelowMarker() {
        let readme = "# Blog\n\(marker)\n- [old.md](old.md?raw=true)\n"
        #expect(EntriesList.adding("new.md", to: readme)
                == "# Blog\n\(marker)\n- [new.md](new.md?raw=true)\n- [old.md](old.md?raw=true)\n")
    }

    @Test func addingWithoutMarkerChangesNothing() {
        #expect(EntriesList.adding("new.md", to: "# My project\n") == nil)
    }

    @Test func addingAlreadyListedChangesNothing() {
        let readme = "\(marker)\n- [new.md](new.md?raw=true)\n"
        #expect(EntriesList.adding("new.md", to: readme) == nil)
    }

    // Names are sorted in reverse, so date names come newest first. Letters
    // sort after digits, so a name that isn't a date ends up on top.
    @Test func rebuiltListsMarkdownFilesNewestFirst() {
        let names = ["2026-12-26-09-00.md", "README.md", "2026-12-27-15-30.md", "photo.png", "a.markdown"]
        #expect(EntriesList.rebuilt(from: names) == """
            \(marker)
            - [a.markdown](a.markdown?raw=true)
            - [2026-12-27-15-30.md](2026-12-27-15-30.md?raw=true)
            - [2026-12-26-09-00.md](2026-12-26-09-00.md?raw=true)

            """)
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

    @Test func savingAddsToMarkedReadme() throws {
        let folder = try makeFolder()
        let readme = folder.appending(path: "README.md")
        try "\(marker)\n".write(to: readme, atomically: true, encoding: .utf8)

        try EntriesList.add(folder.appending(path: "2026-12-27-15-30.md"))

        #expect(try read(readme) == "\(marker)\n- [2026-12-27-15-30.md](2026-12-27-15-30.md?raw=true)\n")
    }

    @Test func savingLeavesUnmarkedReadmeAlone() throws {
        let folder = try makeFolder()
        let readme = folder.appending(path: "README.md")
        try "# Project\n".write(to: readme, atomically: true, encoding: .utf8)

        try EntriesList.add(folder.appending(path: "notes.md"))

        #expect(try read(readme) == "# Project\n")
    }

    @Test func savingWithNoReadmeCreatesNothing() throws {
        let folder = try makeFolder()
        try EntriesList.add(folder.appending(path: "notes.md"))
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "README.md").path()))
    }

    @Test func savingTheReadmeItselfDoesNotListIt() throws {
        let folder = try makeFolder()
        let readme = folder.appending(path: "README.md")
        try "\(marker)\n".write(to: readme, atomically: true, encoding: .utf8)

        try EntriesList.add(readme)

        #expect(try read(readme) == "\(marker)\n")
    }

    @Test func rebuildRefusesUnmarkedReadme() throws {
        let folder = try makeFolder()
        let readme = folder.appending(path: "README.md")
        try "# Someone's project\n".write(to: readme, atomically: true, encoding: .utf8)
        try "a".write(to: folder.appending(path: "notes.md"), atomically: true, encoding: .utf8)

        #expect(throws: EntriesList.RebuildError.notAnEntriesList) {
            try EntriesList.rebuild(in: folder)
        }
        #expect(try read(readme) == "# Someone's project\n")
    }

    @Test func rebuildReplacesEmptiedReadme() throws {
        let folder = try makeFolder()
        try "".write(to: folder.appending(path: "README.md"), atomically: true, encoding: .utf8)
        try "a".write(to: folder.appending(path: "notes.md"), atomically: true, encoding: .utf8)

        try EntriesList.rebuild(in: folder)

        #expect(try read(folder.appending(path: "README.md")) == EntriesList.rebuilt(from: ["notes.md"]))
    }

    @Test func rebuildRecreatesErasedReadme() throws {
        let folder = try makeFolder()
        try "a".write(to: folder.appending(path: "2026-12-27-15-30.md"), atomically: true, encoding: .utf8)
        try "b".write(to: folder.appending(path: "2026-12-26-09-00.md"), atomically: true, encoding: .utf8)

        try EntriesList.rebuild(in: folder)

        #expect(try read(folder.appending(path: "README.md")) == EntriesList.rebuilt(
            from: ["2026-12-27-15-30.md", "2026-12-26-09-00.md"]))
    }
}
