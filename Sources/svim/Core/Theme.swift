import SwiftUI

struct Theme: Codable, Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let colors: ThemeColors

    struct ThemeColors: Codable, Equatable, Hashable {
        let fileTree: FileTreeColors
        let tabs: TabColors
        let statusBar: StatusBarColors

        struct FileTreeColors: Codable, Equatable, Hashable {
            let background: String
            let text: String
            let selectedBackground: String
            let selectedText: String
            let folderIcon: String
            let fileIcon: String
            let scrollBar: String?

            var scrollBarColor: String {
                scrollBar ?? "#505050"  // Default gray color
            }
        }

        struct TabColors: Codable, Equatable, Hashable {
            let background: String
            let activeBackground: String
            let inactiveBackground: String
            let activeText: String
            let inactiveText: String
            let activeTopBorder: String
            let inactiveTopBorder: String
            let separator: String
        }

        struct StatusBarColors: Codable, Equatable, Hashable {
            let background: String
            let text: String
            let highlight: String
        }
    }

    static func == (lhs: Theme, rhs: Theme) -> Bool {
        lhs.id == rhs.id
    }
}

extension Theme {
    func color(from hex: String) -> Color {
        Color(hex: hex)
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }

    func toHex() -> String? {
        guard let components = NSColor(self).cgColor.components, components.count >= 3 else {
            return nil
        }

        let r = Float(components[0])
        let g = Float(components[1])
        let b = Float(components[2])

        return String(format: "#%02lX%02lX%02lX",
                     lroundf(r * 255),
                     lroundf(g * 255),
                     lroundf(b * 255))
    }
}
