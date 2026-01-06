import Foundation
import SwiftUI

struct FilePickerItem: Identifiable {
    let id = UUID()
    let name: String
    let path: String
    let relativePath: String
}

@MainActor
class FilePickerViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var allFiles: [FilePickerItem] = []
    @Published var filteredFiles: [FilePickerItem] = []
    @Published var updateTrigger = 0

    private let rootPath: String
    private let onSelectFile: (String) -> Void

    init(rootPath: String, onSelectFile: @escaping (String) -> Void) {
        self.rootPath = rootPath
        self.onSelectFile = onSelectFile
    }

    func loadFiles() async {
        let fileManager = FileManager.default
        var files: [FilePickerItem] = []

        // Recursively find all files
        if let enumerator = fileManager.enumerator(atPath: rootPath) {
            for case let path as String in enumerator {
                let fullPath = (rootPath as NSString).appendingPathComponent(path)
                var isDir: ObjCBool = false

                if fileManager.fileExists(atPath: fullPath, isDirectory: &isDir), !isDir.boolValue {
                    // Skip hidden files and common ignore patterns
                    if !path.hasPrefix(".") && !path.contains("/.") &&
                       !path.contains("/node_modules/") &&
                       !path.contains("/.git/") &&
                       !path.contains("/.build/") {
                        let fileName = (path as NSString).lastPathComponent
                        files.append(FilePickerItem(
                            name: fileName,
                            path: fullPath,
                            relativePath: path
                        ))
                    }
                }
            }
        }

        allFiles = files.sorted { $0.relativePath < $1.relativePath }
        updateFilteredFiles()
    }

    func updateFilteredFiles() {
        if searchText.isEmpty {
            filteredFiles = []
        } else {
            let lowercasedSearch = searchText.lowercased()

            let matches = allFiles.filter { file in
                file.name.lowercased().contains(lowercasedSearch)
            }

            // Sort by relevance: exact match first, then starts with, then contains
            filteredFiles = matches.sorted { file1, file2 in
                let name1 = file1.name.lowercased()
                let name2 = file2.name.lowercased()

                // Exact match
                if name1 == lowercasedSearch { return true }
                if name2 == lowercasedSearch { return false }

                // Starts with
                let starts1 = name1.hasPrefix(lowercasedSearch)
                let starts2 = name2.hasPrefix(lowercasedSearch)
                if starts1 && !starts2 { return true }
                if starts2 && !starts1 { return false }

                // Otherwise alphabetical
                return name1 < name2
            }.prefix(50).map { $0 }

            updateTrigger += 1
        }
    }

    func selectFile(_ item: FilePickerItem) {
        onSelectFile(item.path)
    }

    func reset() {
        searchText = ""
        filteredFiles = []
    }
}
