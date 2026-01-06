import SwiftUI
import Foundation

class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @Published var currentTheme: Theme
    @Published var availableThemes: [Theme] = []

    private let userDefaultsKey = "selectedThemeId"
    private let themesDirectory = "Themes"

    private init() {
        self.currentTheme = ThemeManager.defaultTheme
        createExampleThemesIfNeeded()
        loadThemes()

        if let savedThemeId = UserDefaults.standard.string(forKey: userDefaultsKey),
           let theme = availableThemes.first(where: { $0.id == savedThemeId }) {
            self.currentTheme = theme
        }
    }

    func selectTheme(_ theme: Theme) {
        currentTheme = theme
        UserDefaults.standard.set(theme.id, forKey: userDefaultsKey)
    }

    private func createExampleThemesIfNeeded() {
        let fileManager = FileManager.default
        guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return
        }

        let themesURL = appSupport.appendingPathComponent("svim/Themes")
        try? fileManager.createDirectory(at: themesURL, withIntermediateDirectories: true)

        let exampleThemes: [(filename: String, theme: Theme)] = [
            ("example-dark.json", ThemeManager.exampleDarkTheme),
            ("example-light.json", ThemeManager.exampleLightTheme)
        ]

        for (filename, theme) in exampleThemes {
            let fileURL = themesURL.appendingPathComponent(filename)

            if !fileManager.fileExists(atPath: fileURL.path) {
                if let data = try? JSONEncoder().encode(theme) {
                    if let prettyJSON = try? JSONSerialization.jsonObject(with: data, options: []),
                       let formatted = try? JSONSerialization.data(withJSONObject: prettyJSON, options: [.prettyPrinted, .sortedKeys]) {
                        try? formatted.write(to: fileURL)
                    } else {
                        try? data.write(to: fileURL)
                    }
                }
            }
        }
    }

    private func loadThemes() {
        availableThemes = [ThemeManager.defaultTheme, ThemeManager.oneDarkTheme]

        let fileManager = FileManager.default
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        guard let themesURL = appSupport?.appendingPathComponent("svim/Themes") else {
            return
        }

        try? fileManager.createDirectory(at: themesURL, withIntermediateDirectories: true)

        guard let files = try? fileManager.contentsOfDirectory(at: themesURL, includingPropertiesForKeys: nil) else {
            return
        }

        for file in files where file.pathExtension == "json" {
            if let data = try? Data(contentsOf: file),
               let theme = try? JSONDecoder().decode(Theme.self, from: data) {
                if !availableThemes.contains(where: { $0.id == theme.id }) {
                    availableThemes.append(theme)
                }
            }
        }
    }

    static var defaultTheme: Theme {
        Theme(
            id: "default",
            name: "Default",
            colors: Theme.ThemeColors(
                fileTree: Theme.ThemeColors.FileTreeColors(
                    background: "#323232",
                    text: "#cccccc",
                    selectedBackground: "#3a3a3a",
                    selectedText: "#ffffff",
                    folderIcon: "#8094b4",
                    fileIcon: "#6c99bb",
                    scrollBar: "#505050"
                ),
                tabs: Theme.ThemeColors.TabColors(
                    background: "#2b2b2b",
                    activeBackground: "#3a3a3a",
                    inactiveBackground: "#2b2b2b",
                    activeText: "#ffffff",
                    inactiveText: "#808080",
                    activeTopBorder: "#4a9eff",
                    inactiveTopBorder: "#2b2b2b",
                    separator: "#1e1e1e"
                ),
                statusBar: Theme.ThemeColors.StatusBarColors(
                    background: "#2b2b2b",
                    text: "#cccccc",
                    highlight: "#4a9eff"
                )
            )
        )
    }

    static var oneDarkTheme: Theme {
        Theme(
            id: "onedark",
            name: "One Dark",
            colors: Theme.ThemeColors(
                fileTree: Theme.ThemeColors.FileTreeColors(
                    background: "#282c34",
                    text: "#abb2bf",
                    selectedBackground: "#2c313a",
                    selectedText: "#ffffff",
                    folderIcon: "#61afef",
                    fileIcon: "#98c379",
                    scrollBar: "#3e4451"
                ),
                tabs: Theme.ThemeColors.TabColors(
                    background: "#21252b",
                    activeBackground: "#282c34",
                    inactiveBackground: "#21252b",
                    activeText: "#abb2bf",
                    inactiveText: "#5c6370",
                    activeTopBorder: "#56b6c2",
                    inactiveTopBorder: "#21252b",
                    separator: "#181a1f"
                ),
                statusBar: Theme.ThemeColors.StatusBarColors(
                    background: "#21252b",
                    text: "#abb2bf",
                    highlight: "#61afef"
                )
            )
        )
    }

    static var exampleDarkTheme: Theme {
        Theme(
            id: "example-dark",
            name: "Example Dark",
            colors: Theme.ThemeColors(
                fileTree: Theme.ThemeColors.FileTreeColors(
                    background: "#252526",
                    text: "#d4d4d4",
                    selectedBackground: "#2a2d2e",
                    selectedText: "#ffffff",
                    folderIcon: "#8094b4",
                    fileIcon: "#6c99bb",
                    scrollBar: "#424242"
                ),
                tabs: Theme.ThemeColors.TabColors(
                    background: "#1e1e1e",
                    activeBackground: "#2d2d2d",
                    inactiveBackground: "#1e1e1e",
                    activeText: "#ffffff",
                    inactiveText: "#808080",
                    activeTopBorder: "#4a9eff",
                    inactiveTopBorder: "#1e1e1e",
                    separator: "#151515"
                ),
                statusBar: Theme.ThemeColors.StatusBarColors(
                    background: "#1e1e1e",
                    text: "#d4d4d4",
                    highlight: "#4a9eff"
                )
            )
        )
    }

    static var exampleLightTheme: Theme {
        Theme(
            id: "example-light",
            name: "Example Light",
            colors: Theme.ThemeColors(
                fileTree: Theme.ThemeColors.FileTreeColors(
                    background: "#e8e8e8",
                    text: "#333333",
                    selectedBackground: "#d0d0d0",
                    selectedText: "#000000",
                    folderIcon: "#3b6ea5",
                    fileIcon: "#5a8f42",
                    scrollBar: "#b0b0b0"
                ),
                tabs: Theme.ThemeColors.TabColors(
                    background: "#f5f5f5",
                    activeBackground: "#ffffff",
                    inactiveBackground: "#f5f5f5",
                    activeText: "#000000",
                    inactiveText: "#666666",
                    activeTopBorder: "#3b82f6",
                    inactiveTopBorder: "#f5f5f5",
                    separator: "#e0e0e0"
                ),
                statusBar: Theme.ThemeColors.StatusBarColors(
                    background: "#f5f5f5",
                    text: "#333333",
                    highlight: "#3b82f6"
                )
            )
        )
    }
}
