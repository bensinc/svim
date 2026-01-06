import Foundation
import SwiftUI
import AppKit

@MainActor
class AppSettings: ObservableObject {
    static let shared = AppSettings()

    @Published var fontName: String {
        didSet {
            UserDefaults.standard.set(fontName, forKey: "fontName")
        }
    }

    @Published var fontSize: Double {
        didSet {
            UserDefaults.standard.set(fontSize, forKey: "fontSize")
        }
    }

    @Published var naturalScrolling: Bool {
        didSet {
            UserDefaults.standard.set(naturalScrolling, forKey: "naturalScrolling")
        }
    }

    private init() {
        self.fontName = UserDefaults.standard.string(forKey: "fontName") ?? "Menlo"
        self.fontSize = UserDefaults.standard.double(forKey: "fontSize")
        self.naturalScrolling = UserDefaults.standard.object(forKey: "naturalScrolling") as? Bool ?? true

        // Default to 14 if not set
        if self.fontSize == 0 {
            self.fontSize = 14
        }
    }

    // Get all available monospace fonts from the system
    static var availableFonts: [String] {
        let fontManager = NSFontManager.shared
        let allFonts = fontManager.availableFontFamilies

        // Filter for monospace fonts
        let monospaceFonts = allFonts.filter { familyName in
            guard let font = NSFont(name: familyName, size: 12) ??
                            NSFont(descriptor: NSFontDescriptor(fontAttributes: [.family: familyName]), size: 12) else {
                return false
            }

            // Check if font is monospace by comparing widths of different characters
            let iWidth = (font.advancement(forGlyph: font.glyph(withName: "i")).width)
            let mWidth = (font.advancement(forGlyph: font.glyph(withName: "m")).width)

            // If i and m have same width (within small tolerance), it's monospace
            return abs(iWidth - mWidth) < 0.1
        }

        // Sort alphabetically and return
        return monospaceFonts.sorted()
    }
}
