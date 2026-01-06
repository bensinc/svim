import SwiftUI
import AppKit

@main
struct SvimApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.openWindow) private var openWindow
    @State private var recentFolders: [String] = RecentFoldersManager.shared.recentFolders

    init() {
        // Set activation policy to regular app (shows in dock, can be focused)
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup(id: "editor", for: String.self) { $folderPath in
            EditorView(initialFolderPath: folderPath)
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Window") {
                    openNewWindow()
                }
                .keyboardShortcut("n", modifiers: .command)
            }

            CommandGroup(after: .newItem) {
                Button("Open Folder...") {
                    openFolderInNewWindow()
                }
                .keyboardShortcut("o", modifiers: .command)

                Divider()

                Menu("Open Recent") {
                    if recentFolders.isEmpty {
                        Text("No Recent Folders")
                            .disabled(true)
                    } else {
                        ForEach(recentFolders, id: \.self) { folderPath in
                            Button(action: {
                                openRecentFolder(folderPath)
                            }) {
                                Text(folderPath)
                            }
                        }

                        Divider()

                        Button("Clear Menu") {
                            clearRecents()
                        }
                    }
                }
            }

            CommandGroup(after: .appInfo) {
                Button("Settings...") {
                    openSettings()
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }

    private func openNewWindow() {
        let homePath = NSHomeDirectory()
        openWindow(id: "editor", value: homePath)
    }

    private func openFolderInNewWindow() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Choose a folder to open"

        if panel.runModal() == .OK, let url = panel.url {
            let path = url.path

            // Save the selected folder path
            UserDefaults.standard.set(path, forKey: "lastOpenedFolder")

            // Add to recent folders
            RecentFoldersManager.shared.addRecentFolder(path)
            loadRecents()

            // Open a new window with this folder path
            openWindow(id: "editor", value: path)
        }
    }

    private func openRecentFolder(_ path: String) {
        // Add to recents (moves it to the top)
        RecentFoldersManager.shared.addRecentFolder(path)
        loadRecents()

        // Open a new window with this folder path
        openWindow(id: "editor", value: path)
    }

    private func clearRecents() {
        RecentFoldersManager.shared.clearRecents()
        loadRecents()
    }

    private func loadRecents() {
        recentFolders = RecentFoldersManager.shared.recentFolders
    }

    private func openSettings() {
        // Post notification to show settings in active window
        NotificationCenter.default.post(name: NSNotification.Name("ShowSettings"), object: nil)
    }
}
