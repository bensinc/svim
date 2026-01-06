import Foundation

struct Cursor: Equatable {
    var grid: Int
    var row: Int
    var col: Int
    var shape: CursorShape = .block

    enum CursorShape {
        case block
        case horizontal
        case vertical
    }
}
