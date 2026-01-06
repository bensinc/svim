import SwiftUI

struct FileIcon {
    let symbolName: String
    let color: Color

    static func icon(for filename: String, isDirectory: Bool) -> FileIcon {
        if isDirectory {
            return FileIcon(symbolName: "folder.fill", color: Color(red: 0.3, green: 0.7, blue: 0.9))
        }

        let ext = (filename as NSString).pathExtension.lowercased()

        switch ext {
        case "swift":
            return FileIcon(symbolName: "swift", color: .orange)
        case "css":
            return FileIcon(symbolName: "paintbrush.fill", color: Color(red: 0.3, green: 0.7, blue: 0.9))
        case "html", "erb":
            return FileIcon(symbolName: "doc.richtext.fill", color: Color(red: 0.9, green: 0.3, blue: 0.3))
        case "js", "ts":
            return FileIcon(symbolName: "curlybraces", color: Color(red: 0.95, green: 0.8, blue: 0.2))
        case "json":
            return FileIcon(symbolName: "doc.badge.gearshape", color: Color(red: 0.5, green: 0.5, blue: 0.5))
        case "md", "txt":
            return FileIcon(symbolName: "doc.text.fill", color: Color(red: 0.5, green: 0.5, blue: 0.8))
        case "png", "jpg", "jpeg", "gif", "svg":
            return FileIcon(symbolName: "photo.fill", color: Color(red: 0.4, green: 0.8, blue: 0.4))
        case "pdf":
            return FileIcon(symbolName: "doc.fill", color: Color(red: 0.9, green: 0.3, blue: 0.3))
        default:
            return FileIcon(symbolName: "doc.fill", color: Color(red: 0.6, green: 0.6, blue: 0.6))
        }
    }
}
