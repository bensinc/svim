import Foundation

@MainActor
class EditorState: ObservableObject {
    @Published var showSidebar = true
    @Published var mode = "normal"
    @Published var tabs: [Tab] = []
    @Published var currentBuffer: String = ""

    struct Tab: Identifiable {
        let id = UUID()
        var name: String
        var path: String?
    }
}
