import SwiftUI
import SwiftTerm

enum SplitArea: String, Codable {
    case main
    case bottom
    case side
}

struct EditorView: View {
    @StateObject private var editorState = EditorState()
    @ObservedObject var settings = AppSettings.shared
    @ObservedObject var themeManager = ThemeManager.shared
    @ObservedObject var mouseTracker = MouseTracker.shared
    @State private var settingsWindow: NSWindow?
    @State private var tabs: [EditorTab] = []
    @State private var mainSelectedTabId: UUID?
    @State private var bottomSelectedTabId: UUID?
    @State private var sideSelectedTabId: UUID?
    @State private var showBottomSplit = false
    @State private var showSideSplit = false
    @State private var tabUpdateTrigger = 0  // Trigger view updates when tabs change
    @State private var statusUpdateTrigger = 0  // Trigger status bar updates
    @State private var showCloseConfirmation = false
    @State private var tabToClose: UUID?
    @State private var fileTreeViewModel: FileTreeViewModel?
    @State private var showFilePicker = false
    @State private var filePickerViewModel: FilePickerViewModel?

    let initialFolderPath: String?

    var mainTabs: [EditorTab] {
        tabs.filter { $0.splitArea == .main }
    }

    var bottomTabs: [EditorTab] {
        tabs.filter { $0.splitArea == .bottom }
    }

    var sideTabs: [EditorTab] {
        tabs.filter { $0.splitArea == .side }
    }

    var selectedTab: EditorTab? {
        if let id = mainSelectedTabId, let tab = tabs.first(where: { $0.id == id && $0.splitArea == .main }) {
            return tab
        }
        if let id = bottomSelectedTabId, let tab = tabs.first(where: { $0.id == id && $0.splitArea == .bottom }) {
            return tab
        }
        if let id = sideSelectedTabId, let tab = tabs.first(where: { $0.id == id && $0.splitArea == .side }) {
            return tab
        }
        return nil
    }

    var body: some View {
        ZStack {
            // Hidden button for Cmd+W to close current tab or window if no tabs
            Button("") {
                if tabs.isEmpty {
                    // No tabs open - close the window
                    NSApplication.shared.keyWindow?.close()
                } else if let tab = selectedTab {
                    // Close the current tab
                    closeTab(tab.id)
                }
            }
            .keyboardShortcut("w", modifiers: .command)
            .hidden()

            // Hidden button for Cmd+N to create new tab
            Button("") {
                addNewTab(to: .main)
            }
            .keyboardShortcut("n", modifiers: .command)
            .hidden()

            // Hidden button for Cmd+P to open file picker
            Button("") {
                showFilePicker = true
            }
            .keyboardShortcut("p", modifiers: .command)
            .hidden()

            SettableHSplitView(initialLeftWidth: 250, minLeftWidth: 200, maxLeftWidth: 500) {
                if editorState.showSidebar, let viewModel = fileTreeViewModel {
                    FileTreeView(viewModel: viewModel)
                }
            } right: {
                // Main horizontal split: left side (main + bottom) vs right side (side split)
                GeometryReader { geometry in
                    HSplitView {
                        // Left vertical split: main (top) vs bottom split
                        GeometryReader { leftGeometry in
                            VSplitView {
                                // Main area (top-left)
                                createTabArea(
                                    splitArea: .main,
                                    tabs: mainTabs,
                                    selectedTabId: $mainSelectedTabId
                                )
                                .frame(
                                    minHeight: showBottomSplit ? 100 : nil,
                                    idealHeight: showBottomSplit ? leftGeometry.size.height / 2 : nil,
                                    maxHeight: showBottomSplit ? .infinity : nil
                                )

                                // Bottom split (below main)
                                if showBottomSplit {
                                    createTabArea(
                                        splitArea: .bottom,
                                        tabs: bottomTabs,
                                        selectedTabId: $bottomSelectedTabId
                                    )
                                    .frame(
                                        minHeight: 100,
                                        idealHeight: leftGeometry.size.height / 2,
                                        maxHeight: .infinity
                                    )
                                }
                            }
                        }
                        .frame(
                            minWidth: showSideSplit ? 200 : nil,
                            idealWidth: showSideSplit ? geometry.size.width / 2 : nil,
                            maxWidth: showSideSplit ? .infinity : nil
                        )

                        // Side split (right of both main and bottom)
                        if showSideSplit {
                            createTabArea(
                                splitArea: .side,
                                tabs: sideTabs,
                                selectedTabId: $sideSelectedTabId
                            )
                            .frame(
                                minWidth: 200,
                                idealWidth: geometry.size.width / 2,
                                maxWidth: .infinity
                            )
                        }
                    }
                }
                .onAppear {
                    // Add local event monitor for scroll events
                    NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
                        // Don't send scroll to nvim if mouse is over file tree
                        if mouseTracker.isOverFileTree {
                            return event
                        }

                        // Determine which tab should receive the scroll based on active split area
                        let targetTab: EditorTab?
                        switch mouseTracker.activeSplitArea {
                        case .main:
                            targetTab = mainSelectedTabId.flatMap { id in tabs.first(where: { $0.id == id && $0.splitArea == .main }) }
                        case .bottom:
                            targetTab = bottomSelectedTabId.flatMap { id in tabs.first(where: { $0.id == id && $0.splitArea == .bottom }) }
                        case .side:
                            targetTab = sideSelectedTabId.flatMap { id in tabs.first(where: { $0.id == id && $0.splitArea == .side }) }
                        case .fileTree, .none:
                            targetTab = nil
                        }

                        guard let targetTab = targetTab else { return event }

                        let scrollDelta = event.scrollingDeltaY

                        // More sensitive: divide by smaller number and ensure at least 1 line
                        var lines = Int(round(scrollDelta / 3.0))

                        // If there's any scroll movement, ensure at least 1 line
                        if scrollDelta != 0 && lines == 0 {
                            lines = scrollDelta > 0 ? 1 : -1
                        }

                        // Invert direction if natural scrolling is disabled
                        if !settings.naturalScrolling {
                            lines = -lines
                        }

                        if lines != 0 {
                            let scrollCommand = lines > 0 ? "\u{05}" : "\u{19}"
                            for _ in 0..<abs(lines) {
                                targetTab.controller.send(text: scrollCommand)
                            }
                        }
                        return event
                    }
                }
            }
        }
        .overlay {
            if showFilePicker, let viewModel = filePickerViewModel {
                ZStack {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                        .onTapGesture {
                            showFilePicker = false
                        }

                    FilePickerView(
                        viewModel: viewModel,
                        isPresented: $showFilePicker
                    )
                    .id(showFilePicker)
                }
                .onAppear {
                    NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                        if event.keyCode == 53 { // Escape
                            showFilePicker = false
                            return nil
                        }
                        return event
                    }
                }
            }
        }
        .frame(minWidth: 800, minHeight: 600)
        .onAppear {
            // Try multiple times to ensure window is ready
            setupTitleBar(attempt: 0)
        }
        .alert("Save Changes?", isPresented: $showCloseConfirmation) {
            Button("Save") {
                if let id = tabToClose, let tab = tabs.first(where: { $0.id == id }) {
                    tab.controller.send(text: ":w\n")
                    performCloseTab(id)
                }
            }
            Button("Don't Save", role: .destructive) {
                if let id = tabToClose {
                    performCloseTab(id)
                }
            }
            Button("Cancel", role: .cancel) {
                tabToClose = nil
            }
        } message: {
            Text("This file has unsaved changes.")
        }
        .onAppear {
            // Initialize file tree view model with provided path or home directory
            let initialPath = initialFolderPath ?? NSHomeDirectory()
            fileTreeViewModel = FileTreeViewModel(rootPath: initialPath, onOpenFile: openFile)

            // Initialize file picker view model (persists for the window lifetime)
            filePickerViewModel = FilePickerViewModel(
                rootPath: initialPath,
                onSelectFile: { path in
                    openFile(path)
                }
            )

            // Listen for settings notification
            NotificationCenter.default.addObserver(
                forName: NSNotification.Name("ShowSettings"),
                object: nil,
                queue: .main
            ) { [self] _ in
                showSettingsWindow()
            }
        }
    }

    @ViewBuilder
    private func createTabArea(
        splitArea: SplitArea,
        tabs: [EditorTab],
        selectedTabId: Binding<UUID?>
    ) -> some View {
        VStack(spacing: 0) {
            // Tab bar
            HStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 2) {
                        ForEach(tabs) { tab in
                            TabButton(
                                title: tab.title,
                                isModified: tab.isModified,
                                isSelected: selectedTabId.wrappedValue == tab.id,
                                theme: themeManager.currentTheme,
                                onSelect: {
                                    selectedTabId.wrappedValue = tab.id
                                },
                                onClose: { closeTab(tab.id) },
                                contextMenu: {
                                    showContextMenu(for: tab)
                                }
                            )
                        }

                        // New tab button
                        Button(action: { addNewTab(to: splitArea) }) {
                            Image(systemName: "plus")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color(hex: themeManager.currentTheme.colors.tabs.activeText))
                                .frame(width: 24, height: 24)
                                .background(
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color(hex: themeManager.currentTheme.colors.tabs.activeText).opacity(0.1))
                                )
                        }
                        .buttonStyle(.plain)
                        .focusable(false)
                        .padding(.leading, tabs.isEmpty ? 0 : 8)
                    }
                    .padding(.horizontal, 8)
                    .id(tabUpdateTrigger)
                }
            }
            .frame(height: 32)
            .background(Color(hex: themeManager.currentTheme.colors.tabs.background))

            // Content area - show placeholder if empty, otherwise show terminals
            if tabs.isEmpty {
                // Empty state placeholder
                VStack {
                    Spacer()
                    Text("No tabs open")
                        .foregroundColor(Color(hex: themeManager.currentTheme.colors.tabs.inactiveText).opacity(0.5))
                        .font(.system(size: 14))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(hex: themeManager.currentTheme.colors.tabs.background))
            } else {
                // Terminal content
                ZStack {
                    ForEach(tabs) { tab in
                        TerminalViewWrapper(
                            controller: tab.controller,
                            settings: settings,
                            isSelected: selectedTabId.wrappedValue == tab.id,
                            shouldOpenBlank: tab.shouldOpenBlank
                        )
                        .id(tab.id)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .opacity(selectedTabId.wrappedValue == tab.id ? 1 : 0)
                        .allowsHitTesting(selectedTabId.wrappedValue == tab.id)
                    }
                }

                // Status bar (show for selected tab in this area)
                if let tabId = selectedTabId.wrappedValue,
                   let tab = tabs.first(where: { $0.id == tabId }) {
                    StatusBarView(statusInfo: tab.statusInfo)
                        .id(statusUpdateTrigger)
                }
            }
        }
        .background(Color(hex: themeManager.currentTheme.colors.tabs.background))
        .background(SplitAreaMouseTracker(splitArea: splitArea, mouseTracker: mouseTracker))
    }

    private func setupTitleBar(attempt: Int) {
        // Try to find the window using multiple methods
        var window: NSWindow?

        // First try to get the key window
        if let keyWindow = NSApp.keyWindow {
            window = keyWindow
        }
        // Then try to get any window for this app
        else if let mainWindow = NSApp.windows.first(where: { $0.isVisible }) {
            window = mainWindow
        }

        if let window = window {
            addTitleBarContent(to: window)
        } else if attempt < 10 {
            // Retry with exponential backoff (up to 10 attempts)
            let delay = 0.05 * Double(attempt + 1)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                self.setupTitleBar(attempt: attempt + 1)
            }
        }
    }

    private func showSettingsWindow() {
        if let window = settingsWindow {
            window.makeKeyAndOrderFront(nil)
            return
        }

        let settingsView = SettingsView(settings: settings, onFontChanged: handleFontChanged)
        let hostingController = NSHostingController(rootView: settingsView)

        let window = NSWindow(contentViewController: hostingController)
        window.title = "Settings"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.center()
        window.makeKeyAndOrderFront(nil)

        settingsWindow = window
    }

    private func addTitleBarContent(to window: NSWindow) {
        guard let titlebarView = window.standardWindowButton(.closeButton)?.superview else {
            return
        }

        // Remove any existing title bar content we added
        titlebarView.subviews.forEach { view in
            if view.identifier?.rawValue == "customTitleBarContent" ||
               view.identifier?.rawValue == "splitButtonsStackView" {
                view.removeFromSuperview()
            }
        }

        let stackView = NSStackView()
        stackView.orientation = .horizontal
        stackView.spacing = 8
        stackView.alignment = .centerY
        stackView.identifier = NSUserInterfaceItemIdentifier("customTitleBarContent")
        stackView.translatesAutoresizingMaskIntoConstraints = false

        // App icon
        if let appIcon = NSApp.applicationIconImage {
            let imageView = NSImageView(image: appIcon)
            imageView.imageScaling = .scaleProportionallyUpOrDown
            imageView.translatesAutoresizingMaskIntoConstraints = false
            imageView.widthAnchor.constraint(equalToConstant: 20).isActive = true
            imageView.heightAnchor.constraint(equalToConstant: 20).isActive = true
            stackView.addArrangedSubview(imageView)
        }

        // Separator
        let separatorLabel = NSTextField(labelWithString: "/")
        separatorLabel.font = .systemFont(ofSize: 13, weight: .medium)
        separatorLabel.textColor = NSColor(Color(hex: themeManager.currentTheme.colors.fileTree.text)).withAlphaComponent(0.5)
        stackView.addArrangedSubview(separatorLabel)

        // Directory name
        let directoryName = fileTreeViewModel?.currentDirectoryName ?? ""
        let nameLabel = NSTextField(labelWithString: directoryName)
        nameLabel.font = .systemFont(ofSize: 13, weight: .medium)
        nameLabel.textColor = NSColor(Color(hex: themeManager.currentTheme.colors.fileTree.text))
        stackView.addArrangedSubview(nameLabel)

        titlebarView.addSubview(stackView)

        NSLayoutConstraint.activate([
            stackView.leadingAnchor.constraint(equalTo: titlebarView.leadingAnchor, constant: 80),
            stackView.centerYAnchor.constraint(equalTo: titlebarView.centerYAnchor)
        ])
    }

    private func addNewTab(to splitArea: SplitArea = .main) {
        let tab = EditorTab(title: "nvim", splitArea: splitArea)
        tab.onTitleUpdated = { [self] in
            tabUpdateTrigger += 1
        }
        tab.onStatusUpdated = { [self] in
            statusUpdateTrigger += 1
        }
        tabs.append(tab)

        // Set appropriate selected tab ID based on split area
        switch splitArea {
        case .main:
            mainSelectedTabId = tab.id
        case .bottom:
            bottomSelectedTabId = tab.id
        case .side:
            sideSelectedTabId = tab.id
        }
    }

    private func closeTab(_ id: UUID) {
        if let tab = tabs.first(where: { $0.id == id }), tab.isModified {
            tabToClose = id
            showCloseConfirmation = true
        } else {
            performCloseTab(id)
        }
    }

    private func performCloseTab(_ id: UUID) {
        guard let tab = tabs.first(where: { $0.id == id }) else { return }
        let area = tab.splitArea

        tabs.removeAll { $0.id == id }

        // Update the appropriate selected tab ID
        switch area {
        case .main:
            if mainSelectedTabId == id {
                mainSelectedTabId = mainTabs.first?.id
            }
        case .bottom:
            if bottomSelectedTabId == id {
                bottomSelectedTabId = bottomTabs.first?.id
            }
        case .side:
            if sideSelectedTabId == id {
                sideSelectedTabId = sideTabs.first?.id
            }
        }

        // Don't auto-close window when tabs become empty
        // Let the user close it with Cmd+W if desired
    }

    private func toggleBottomSplit() {
        showBottomSplit.toggle()

        if !showBottomSplit {
            // Move all tabs from bottom back to main
            for tab in bottomTabs {
                tab.splitArea = .main
            }
            if let firstMainTab = mainTabs.first {
                mainSelectedTabId = firstMainTab.id
            }
            bottomSelectedTabId = nil
        }

        tabUpdateTrigger += 1
    }

    private func toggleSideSplit() {
        showSideSplit.toggle()

        if !showSideSplit {
            // Move all tabs from side back to main
            for tab in sideTabs {
                tab.splitArea = .main
            }
            if let firstMainTab = mainTabs.first {
                mainSelectedTabId = firstMainTab.id
            }
            sideSelectedTabId = nil
        }

        tabUpdateTrigger += 1
    }

    @ViewBuilder
    private func showContextMenu(for tab: EditorTab) -> some View {
        Group {
            // Move to main/bottom
            if tab.splitArea == .main {
                Button("Send to Bottom") {
                    moveTab(tab, to: .bottom)
                }
            } else if tab.splitArea == .bottom {
                Button("Send to Top") {
                    moveTab(tab, to: .main)
                }
            }

            // Move to/from side
            if tab.splitArea == .side {
                Button("Send to Left") {
                    moveTab(tab, to: .main)
                }
            } else {
                Button("Send to Right") {
                    moveTab(tab, to: .side)
                }
            }
        }
    }

    private func moveTab(_ tab: EditorTab, to newArea: SplitArea) {
        let oldArea = tab.splitArea

        // Open the split if it's not already open
        if newArea == .bottom && !showBottomSplit {
            showBottomSplit = true
        } else if newArea == .side && !showSideSplit {
            showSideSplit = true
        }

        // Update the tab's split area
        tab.splitArea = newArea

        // Update selection: deselect from old area, select in new area
        switch oldArea {
        case .main:
            if mainSelectedTabId == tab.id {
                mainSelectedTabId = mainTabs.first?.id
            }
        case .bottom:
            if bottomSelectedTabId == tab.id {
                bottomSelectedTabId = bottomTabs.first?.id
            }
        case .side:
            if sideSelectedTabId == tab.id {
                sideSelectedTabId = sideTabs.first?.id
            }
        }

        // Select the tab in the new area
        switch newArea {
        case .main:
            mainSelectedTabId = tab.id
        case .bottom:
            bottomSelectedTabId = tab.id
        case .side:
            sideSelectedTabId = tab.id
        }

        tabUpdateTrigger += 1
    }

    private func handleFontChanged() {
    }

    private func openFile(_ path: String) {
        let filename = URL(fileURLWithPath: path).lastPathComponent

        // Check if a tab with this exact file path is already open
        if let existingTab = tabs.first(where: { $0.filePath == path }) {
            // Switch to the existing tab in its area
            switch existingTab.splitArea {
            case .main:
                mainSelectedTabId = existingTab.id
            case .bottom:
                bottomSelectedTabId = existingTab.id
            case .side:
                sideSelectedTabId = existingTab.id
            }
            return
        }

        // Determine which split area to open the file in (based on current selection)
        let targetArea: SplitArea
        if let _ = selectedTab {
            targetArea = selectedTab!.splitArea
        } else {
            targetArea = .main
        }

        // If there's only one tab and it's blank in the target area, close it
        let areaTabs = tabs.filter { $0.splitArea == targetArea }
        if areaTabs.count == 1, let firstTab = areaTabs.first, firstTab.shouldOpenBlank && firstTab.title == "[No Name]" {
            tabs.removeAll { $0.id == firstTab.id }
        }

        // Create a new tab for the file
        let tab = EditorTab(title: filename, shouldOpenBlank: false, filePath: path, splitArea: targetArea)
        tab.onTitleUpdated = { [self] in
            tabUpdateTrigger += 1
        }
        tab.onStatusUpdated = { [self] in
            statusUpdateTrigger += 1
        }
        tabs.append(tab)

        // Select the tab in the appropriate area
        switch targetArea {
        case .main:
            mainSelectedTabId = tab.id
        case .bottom:
            bottomSelectedTabId = tab.id
        case .side:
            sideSelectedTabId = tab.id
        }

        // Open the file in the new tab after a short delay (let terminal initialize)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            tab.controller.send(text: ":edit \(path)\n")
        }
    }

    func openFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Choose a folder to open"

        if panel.runModal() == .OK, let url = panel.url {
            fileTreeViewModel?.rootPath = url.path
            UserDefaults.standard.set(url.path, forKey: "lastOpenedFolder")
        }
    }
}

struct SplitAreaMouseTracker: NSViewRepresentable {
    let splitArea: SplitArea
    let mouseTracker: MouseTracker

    func makeNSView(context: Context) -> SplitAreaMouseTrackingView {
        return SplitAreaMouseTrackingView(splitArea: splitArea, mouseTracker: mouseTracker)
    }

    func updateNSView(_ nsView: SplitAreaMouseTrackingView, context: Context) {}
}

class SplitAreaMouseTrackingView: NSView {
    let splitArea: SplitArea
    let mouseTracker: MouseTracker
    var trackingArea: NSTrackingArea?

    init(splitArea: SplitArea, mouseTracker: MouseTracker) {
        self.splitArea = splitArea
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
        let activeSplit: ActiveSplitArea
        switch splitArea {
        case .main: activeSplit = .main
        case .bottom: activeSplit = .bottom
        case .side: activeSplit = .side
        }
        mouseTracker.activeSplitArea = activeSplit
    }

    override func mouseExited(with event: NSEvent) {
        mouseTracker.activeSplitArea = .none
    }
}

@MainActor
class EditorTab: Identifiable, ObservableObject {
    let id = UUID()
    @Published var title: String {
        didSet {
            onTitleUpdated?()
        }
    }
    @Published var isModified: Bool = false {
        didSet {
            onTitleUpdated?()
        }
    }
    @Published var statusInfo: StatusInfo = StatusInfo()
    @Published var splitArea: SplitArea = .main
    let controller: NeovimTerminalController
    var onTitleUpdated: (() -> Void)?
    var onStatusUpdated: (() -> Void)?
    let shouldOpenBlank: Bool  // Whether to open with empty buffer
    var filePath: String?  // Full path to the file opened in this tab

    init(title: String, shouldOpenBlank: Bool = true, filePath: String? = nil, splitArea: SplitArea = .main) {
        self.title = title
        self.shouldOpenBlank = shouldOpenBlank
        self.filePath = filePath
        self.splitArea = splitArea
        self.controller = NeovimTerminalController()

        // Set up title update callback
        self.controller.onTitleChanged = { [weak self] newTitle in
            Task { @MainActor in
                // Parse status from title
                // Format: "filename.txt | modified | MODE | line,col"
                self?.parseStatus(from: newTitle)
            }
        }
    }

    private func parseStatus(from titleString: String) {
        // Split by | separator
        let parts = titleString.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }

        if parts.count >= 1 {
            title = parts[0]
        }

        if parts.count >= 2 {
            // Check if modified (+ or -)
            isModified = parts[1] == "+"
        }

        if parts.count >= 3 {
            // Map vim mode characters to readable names
            let modeChar = parts[2]
            statusInfo.mode = mapVimMode(modeChar)
        }

        if parts.count >= 4 {
            // Parse line,col
            let pos = parts[3].split(separator: ",")
            if pos.count == 2 {
                statusInfo.line = String(pos[0])
                statusInfo.column = String(pos[1])
            }
        }

        onStatusUpdated?()
    }

    private func mapVimMode(_ mode: String) -> String {
        switch mode {
        case "n": return "NORMAL"
        case "i": return "INSERT"
        case "v": return "VISUAL"
        case "V": return "V-LINE"
        case "\u{16}": return "V-BLOCK"  // Ctrl-V
        case "c": return "COMMAND"
        case "R": return "REPLACE"
        case "t": return "TERMINAL"
        default: return mode.uppercased()
        }
    }
}

struct TabButton<ContextMenu: View>: View {
    let title: String
    let isModified: Bool
    let isSelected: Bool
    let theme: Theme
    let onSelect: () -> Void
    let onClose: () -> Void
    let contextMenu: () -> ContextMenu

    @State private var isHovering = false

    var body: some View {
        VStack(spacing: 0) {
            // Top border line
            Rectangle()
                .fill(isSelected ?
                    Color(hex: theme.colors.tabs.activeTopBorder) :
                    Color(hex: theme.colors.tabs.inactiveTopBorder))
                .frame(height: 2)

            HStack(spacing: 6) {
                // File icon
                let icon = FileIcon.icon(for: title, isDirectory: false)
                Image(systemName: icon.symbolName)
                    .foregroundColor(icon.color)
                    .font(.system(size: 12))

                Text(title)
                    .font(.system(size: 12))
                    .foregroundColor(isSelected ?
                        Color(hex: theme.colors.tabs.activeText) :
                        Color(hex: theme.colors.tabs.inactiveText))

                if isModified {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 6, height: 6)
                }

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8))
                        .foregroundColor(Color(hex: theme.colors.tabs.inactiveText))
                }
                .buttonStyle(.plain)
                .opacity(isHovering ? 1 : 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .background(isSelected ?
            Color(hex: theme.colors.tabs.activeBackground) :
            Color(hex: theme.colors.tabs.inactiveBackground))
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .onHover { hovering in
            isHovering = hovering
        }
        .contextMenu {
            contextMenu()
        }
        .fixedSize()
    }
}

// Custom container to ensure scroll events reach the terminal
class TerminalContainer: NSView {
    var terminalView: LocalProcessTerminalView?
    weak var controller: NeovimTerminalController?

    override func scrollWheel(with event: NSEvent) {
        // Convert scroll delta to line scrolling
        let scrollDelta = event.scrollingDeltaY
        let lines = Int(scrollDelta / 10.0) // Adjust sensitivity

        if lines != 0 {
            // Send Ctrl+Y (scroll up) or Ctrl+E (scroll down) to nvim
            let scrollCommand = lines > 0 ? "\u{05}" : "\u{19}" // Ctrl+E or Ctrl+Y
            for _ in 0..<abs(lines) {
                terminalView?.send(txt: scrollCommand)
            }
            return
        }

        // Forward to terminal for other cases
        terminalView?.scrollWheel(with: event)
        super.scrollWheel(with: event)
    }

    override var acceptsFirstResponder: Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        // Make sure events go to the terminal view
        return terminalView?.hitTest(terminalView?.convert(point, from: self) ?? point)
    }
}

struct TerminalViewWrapper: NSViewRepresentable {
    @ObservedObject var controller: NeovimTerminalController
    @ObservedObject var settings: AppSettings
    let isSelected: Bool
    let shouldOpenBlank: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    class Coordinator: NSObject {
        // Coordinator to manage events
    }

    func makeNSView(context: Context) -> TerminalContainer {
        let container = TerminalContainer(frame: .zero)

        // Reuse existing terminal if it exists (e.g., when moving tabs between splits)
        if let existingTerminal = controller.terminal {
            container.terminalView = existingTerminal
            container.controller = controller

            // Remove from old superview if needed
            existingTerminal.removeFromSuperview()

            // Add to new container
            container.addSubview(existingTerminal)
            existingTerminal.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                existingTerminal.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                existingTerminal.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                existingTerminal.topAnchor.constraint(equalTo: container.topAnchor),
                existingTerminal.bottomAnchor.constraint(equalTo: container.bottomAnchor)
            ])

            return container
        }

        // Create new terminal
        let terminal = LocalProcessTerminalView(frame: .zero)
        terminal.font = NSFont(name: settings.fontName, size: settings.fontSize) ?? NSFont.monospacedSystemFont(ofSize: settings.fontSize, weight: .regular)

        // Enable mouse event handling
        terminal.allowMouseReporting = true

        container.terminalView = terminal
        container.controller = controller
        container.addSubview(terminal)
        terminal.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            terminal.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            terminal.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            terminal.topAnchor.constraint(equalTo: container.topAnchor),
            terminal.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        controller.terminal = terminal
        terminal.processDelegate = controller

        // Start Neovim with custom title string and hidden status displays
        let neovimPath = "/opt/homebrew/bin/nvim"

        // Build minimal environment with just PATH for clipboard utilities (pbcopy/pbpaste)
        let paths = [
            "/usr/bin",
            "/bin",
            "/usr/sbin",
            "/sbin",
            "/usr/local/bin",
            "/opt/homebrew/bin"
        ]
        let envArray = [
            "PATH=\(paths.joined(separator: ":"))",
            "HOME=\(NSHomeDirectory())",
            "TERM=xterm-256color",
            "SVIM=1"
        ]

        terminal.startProcess(
            executable: neovimPath,
            args: [
                "-c", "set laststatus=0",             // Hide neovim's status line
                "-c", "set noshowmode",               // Hide mode message (--INSERT--)
                "-c", "set noruler",                  // Hide line/col in command line
                "-c", "set noshowcmd",                // Hide command in status area
                "-c", "set clipboard=unnamed",        // Use system clipboard for yank/paste
                "-c", "set mouse=a",                  // Enable mouse support (scrolling, clicking)
                "-c", "set title",                    // Enable title setting
                "-c", "set titlestring=%t\\ \\|\\ %{&modified?'+':'-'}\\ \\|\\ %{mode()}\\ \\|\\ %l,%c",  // filename | modified | mode | line,col
                "-c", "lua vim.g.svim=1"              // Set SVIM marker for plugin detection
            ],
            environment: envArray
        )



        return container
    }

    func updateNSView(_ nsView: TerminalContainer, context: Context) {
        guard let terminal = nsView.terminalView else { return }

        // Update font if it changed
        let newFont = NSFont(name: settings.fontName, size: settings.fontSize) ?? NSFont.monospacedSystemFont(ofSize: settings.fontSize, weight: .regular)
        if terminal.font != newFont {
            terminal.font = newFont
        }

        // Focus the terminal when this tab is selected
        if isSelected {
            DispatchQueue.main.async {
                nsView.window?.makeFirstResponder(terminal)
            }
        }
    }
}

