import Foundation
import SwiftUI

class FileItem: Identifiable, ObservableObject {
    let id = UUID()
    let name: String
    let path: String
    let isDirectory: Bool
    @Published var isExpanded: Bool = false
    @Published var children: [FileItem] = []
    var parent: FileItem?

    init(name: String, path: String, isDirectory: Bool) {
        self.name = name
        self.path = path
        self.isDirectory = isDirectory
    }
}

@MainActor
class FileTreeViewModel: ObservableObject {
    @Published var rootItems: [FileItem] = []
    @Published var treeUpdateTrigger = 0
    var rootPath: String {
        didSet {
            if rootPath != oldValue {
                Task {
                    await loadCurrentDirectory()
                }
            }
        }
    }
    private let onOpenFile: (String) -> Void

    init(rootPath: String, onOpenFile: @escaping (String) -> Void) {
        self.rootPath = rootPath
        self.onOpenFile = onOpenFile
    }

    func loadCurrentDirectory() async {
        await loadDirectory(at: rootPath, into: nil)
    }

    private func loadDirectory(at path: String, into parent: FileItem?) async {
        let fileManager = FileManager.default

        do {
            let contents = try fileManager.contentsOfDirectory(atPath: path)

            var items: [FileItem] = []

            for filename in contents {
                // Skip hidden files
                if filename.hasPrefix(".") { continue }

                let fullPath = (path as NSString).appendingPathComponent(filename)
                var isDir: ObjCBool = false

                if fileManager.fileExists(atPath: fullPath, isDirectory: &isDir) {
                    let item = FileItem(
                        name: filename,
                        path: fullPath,
                        isDirectory: isDir.boolValue
                    )
                    item.parent = parent
                    items.append(item)
                }
            }

            // Sort: directories first, then alphabetically
            items.sort { a, b in
                if a.isDirectory != b.isDirectory {
                    return a.isDirectory
                }
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }

            if let parent = parent {
                parent.children = items
            } else {
                self.rootItems = items
            }
        } catch {
        }
    }

    func toggleExpanded(_ item: FileItem) async {
        if !item.isDirectory { return }

        item.isExpanded.toggle()

        if item.isExpanded && item.children.isEmpty {
            await loadDirectory(at: item.path, into: item)
        }

        // Trigger view update
        treeUpdateTrigger += 1
    }

    func openFile(_ file: FileItem) async {
        if file.isDirectory {
            await toggleExpanded(file)
            return
        }

        // Escape spaces in path for shell
        let escapedPath = file.path.replacingOccurrences(of: " ", with: "\\ ")
        onOpenFile(escapedPath)
    }

    func navigateUp() async {
        let parentPath = (rootPath as NSString).deletingLastPathComponent
        if parentPath != rootPath {
            rootPath = parentPath
            await loadCurrentDirectory()
        }
    }

    var currentDirectoryName: String {
        return (rootPath as NSString).lastPathComponent
    }

    // Flatten the tree for display
    func flattenedItems() -> [FileItem] {
        var result: [FileItem] = []

        func addItem(_ item: FileItem, depth: Int = 0) {
            result.append(item)
            if item.isDirectory && item.isExpanded {
                for child in item.children {
                    addItem(child, depth: depth + 1)
                }
            }
        }

        for item in rootItems {
            addItem(item)
        }

        return result
    }

    func depth(of item: FileItem) -> Int {
        var depth = 0
        var current = item.parent
        while current != nil {
            depth += 1
            current = current?.parent
        }
        return depth
    }
}
