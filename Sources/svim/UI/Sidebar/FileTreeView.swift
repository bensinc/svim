import SwiftUI
import AppKit

struct FileTreeView: View {
    @ObservedObject var viewModel: FileTreeViewModel
    @ObservedObject var themeManager = ThemeManager.shared
    @ObservedObject var mouseTracker = MouseTracker.shared
    @State private var selectedItem: FileItem?

    var body: some View {
        GeometryReader { geometry in
            ScrollView([.vertical], showsIndicators: true) {
                VStack(alignment: .center, spacing: 0) {
                    ForEach(viewModel.flattenedItems()) { file in
                        FileRowView(
                            file: file,
                            depth: viewModel.depth(of: file),
                            isSelected: selectedItem?.id == file.id,
                            theme: themeManager.currentTheme
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedItem = file
                            Task {
                                await viewModel.openFile(file)
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
                .id(viewModel.treeUpdateTrigger)
            }
            .clipped()
//            .frame(width: geometry.size.width, height: geometry.size.height - 52)
//            .offset(y: 52)
            .background(Color(hex: themeManager.currentTheme.colors.fileTree.background))
            .background(MouseTrackingView(mouseTracker: mouseTracker))
        }
        .task {
            await viewModel.loadCurrentDirectory()
        }
    }
}

struct MouseTrackingView: NSViewRepresentable {
    let mouseTracker: MouseTracker

    func makeNSView(context: Context) -> MouseTrackingNSView {
        return MouseTrackingNSView(mouseTracker: mouseTracker)
    }

    func updateNSView(_ nsView: MouseTrackingNSView, context: Context) {}
}

class MouseTrackingNSView: NSView {
    let mouseTracker: MouseTracker
    var trackingArea: NSTrackingArea?

    init(mouseTracker: MouseTracker) {
        self.mouseTracker = mouseTracker
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        if let trackingArea = trackingArea {
            removeTrackingArea(trackingArea)
        }

        trackingArea = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )

        if let trackingArea = trackingArea {
            addTrackingArea(trackingArea)
        }
    }

    override func mouseEntered(with event: NSEvent) {
        mouseTracker.isOverFileTree = true
        mouseTracker.activeSplitArea = .fileTree
    }

    override func mouseExited(with event: NSEvent) {
        mouseTracker.isOverFileTree = false
        mouseTracker.activeSplitArea = .none
    }
}

struct FileRowView: View {
    @ObservedObject var file: FileItem
    let depth: Int
    let isSelected: Bool
    let theme: Theme

    var body: some View {
        HStack(spacing: 4) {
            // Indentation
            if depth > 0 {
                Color.clear
                    .frame(width: CGFloat(depth * 16))
            }

            // Expand/collapse arrow for directories
            if file.isDirectory {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(Color(hex: theme.colors.fileTree.text).opacity(0.6))
                    .rotationEffect(.degrees(file.isExpanded ? 90 : 0))
                    .frame(width: 12)
            } else {
                Color.clear.frame(width: 12)
            }

            // File icon
            let icon = FileIcon.icon(for: file.name, isDirectory: file.isDirectory)
            Image(systemName: icon.symbolName)
                .foregroundColor(file.isDirectory ?
                    Color(hex: theme.colors.fileTree.folderIcon) :
                    Color(hex: theme.colors.fileTree.fileIcon))
                .font(.system(size: 14))
                .frame(width: 16)

            // File name
            Text(file.name)
                .font(.system(size: 13))
                .foregroundColor(isSelected ?
                    Color(hex: theme.colors.fileTree.selectedText) :
                    Color(hex: theme.colors.fileTree.text))
                .fixedSize(horizontal: true, vertical: false)

            Spacer(minLength: 0)
        }
        .padding(.leading, 6)
        .padding(.trailing, 8)
        .padding(.vertical, 3)
        .background(isSelected ? Color(hex: theme.colors.fileTree.selectedBackground) : Color.clear)
        .contentShape(Rectangle())
    }
}

struct StyledScrollView<Content: View>: NSViewRepresentable {
    let scrollBarColor: Color
    let content: Content

    init(scrollBarColor: Color, @ViewBuilder content: () -> Content) {
        self.scrollBarColor = scrollBarColor
        self.content = content()
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = false
        scrollView.drawsBackground = false
        scrollView.automaticallyAdjustsContentInsets = true

        // Create hosting view for SwiftUI content
        let hostingView = NSHostingView(rootView: content)
        hostingView.autoresizingMask = [.width, .height]

        scrollView.documentView = hostingView

        // Style the vertical scroller
        if let verticalScroller = scrollView.verticalScroller {
            let scrollerColor = NSColor(scrollBarColor)
            verticalScroller.wantsLayer = true

            // Create a custom scroller appearance
            DispatchQueue.main.async {
                if let layer = verticalScroller.layer {
                    layer.backgroundColor = scrollerColor.cgColor
                    layer.cornerRadius = 4
                }
            }
        }

        // Style the horizontal scroller
        if let horizontalScroller = scrollView.horizontalScroller {
            let scrollerColor = NSColor(scrollBarColor)
            horizontalScroller.wantsLayer = true

            DispatchQueue.main.async {
                if let layer = horizontalScroller.layer {
                    layer.backgroundColor = scrollerColor.cgColor
                    layer.cornerRadius = 4
                }
            }
        }

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        // Update the hosting view content
        if let hostingView = scrollView.documentView as? NSHostingView<Content> {
            hostingView.rootView = content
        }

        // Update vertical scroller color
        if let verticalScroller = scrollView.verticalScroller {
            let scrollerColor = NSColor(scrollBarColor)
            DispatchQueue.main.async {
                if let layer = verticalScroller.layer {
                    layer.backgroundColor = scrollerColor.cgColor
                }
            }
        }

        // Update horizontal scroller color
        if let horizontalScroller = scrollView.horizontalScroller {
            let scrollerColor = NSColor(scrollBarColor)
            DispatchQueue.main.async {
                if let layer = horizontalScroller.layer {
                    layer.backgroundColor = scrollerColor.cgColor
                }
            }
        }
    }
}
