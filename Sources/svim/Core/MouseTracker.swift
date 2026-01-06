import Foundation

enum ActiveSplitArea {
    case main
    case bottom
    case side
    case fileTree
    case none
}

class MouseTracker: ObservableObject {
    static let shared = MouseTracker()

    @Published var isOverFileTree = false
    @Published var activeSplitArea: ActiveSplitArea = .none

    private init() {}
}
