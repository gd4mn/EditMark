// The look of the app: the same fonts and colours as the website
// (Github-Lqnding-Page), so writing an entry looks like reading it there.
import SwiftUI
import CoreText

// An `enum` with no cases can't be created; here it is just a namespace that
// groups related constants, written `Theme.ink`, `Theme.accent` and so on.
enum Theme {

    // The site's CSS colours. `Color(red:green:blue:)` takes values from 0
    // to 1, so each hex pair (0–255) is divided by 255.

    /// The text colour, #141414 (`--ink`): almost black.
    static let ink = Color(red: 0x14 / 255, green: 0x14 / 255, blue: 0x14 / 255)

    /// Secondary text, `--muted`: the ink at 60%.
    static let muted = ink.opacity(0.6)

    /// Hairlines, `--line`: the ink at 16%.
    static let line = ink.opacity(0.16)

    /// The red-orange accent, #d23f1d (`--accent`).
    static let accent = Color(red: 0xd2 / 255, green: 0x3f / 255, blue: 0x1d / 255)

    /// The page background: white.
    static let paper = Color.white

    /// The editing area: #f5f5f5, a touch darker than the paper around it,
    /// so the place to type stands out a little.
    static let editorPaper = Color(red: 0xf5 / 255, green: 0xf5 / 255, blue: 0xf5 / 255)

    // The fonts. Both come with the app (in the Fonts folder) and are free to
    // share under the SIL Open Font License, whose text is alongside them.

    /// Jost, the site's display font (`--font-display`), for the logo.
    static func display(size: CGFloat) -> Font {
        .custom("Jost", size: size)
    }

    /// Courier Prime, the font the site sets entries in (`--font-type`),
    /// for the text being edited and the small labels.
    static func type(size: CGFloat) -> Font {
        .custom("Courier Prime", size: size)
    }

    /// Makes the bundled fonts available to this app (and only this app).
    /// Call it once, before any window opens.
    static func registerFonts() {
        // `Bundle.main` is the app itself. Ask it for every .ttf file it holds;
        // `?? []` uses an empty list if it finds none.
        let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        for url in urls {
            // Core Text is the lower-level framework that draws text. `.process`
            // means the font is registered only while the app runs. If this
            // fails, SwiftUI falls back to the system font, so we ignore it.
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
