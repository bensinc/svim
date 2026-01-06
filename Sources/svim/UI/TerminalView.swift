import SwiftUI
import SwiftTerm

class TerminalContainerView: NSView {
    let mouseTracker: MouseTracker
    let terminal: LocalProcessTerminalView

    init(frame: NSRect, terminal: LocalProcessTerminalView, mouseTracker: MouseTracker) {
        self.terminal = terminal
        self.mouseTracker = mouseTracker
        super.init(frame: frame)

        addSubview(terminal)
        terminal.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            terminal.leadingAnchor.constraint(equalTo: leadingAnchor),
            terminal.trailingAnchor.constraint(equalTo: trailingAnchor),
            terminal.topAnchor.constraint(equalTo: topAnchor),
            terminal.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        // Ensure we can receive events
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool {
        return true
    }

    override func scrollWheel(with event: NSEvent) {
        // Only forward scroll events to terminal if mouse is NOT over file tree
        if !mouseTracker.isOverFileTree {
            terminal.scrollWheel(with: event)
        }
    }
}

struct TerminalView: NSViewRepresentable {
    @ObservedObject var settings: AppSettings
    @StateObject private var controller = NeovimTerminalController()
    @ObservedObject var mouseTracker = MouseTracker.shared
    let socketPath: String

    func makeNSView(context: Context) -> TerminalContainerView {
        let terminal = LocalProcessTerminalView(frame: .zero)
        terminal.font = NSFont(name: settings.fontName, size: settings.fontSize) ?? NSFont.monospacedSystemFont(ofSize: settings.fontSize, weight: .regular)

        controller.terminal = terminal
        terminal.processDelegate = controller

        // Start Neovim with RPC socket
        let neovimPath = "/opt/homebrew/bin/nvim"
        terminal.startProcess(
            executable: neovimPath,
            args: ["--listen", socketPath],
            environment: nil
        )

        let container = TerminalContainerView(frame: .zero, terminal: terminal, mouseTracker: mouseTracker)
        return container
    }

    func updateNSView(_ nsView: TerminalContainerView, context: Context) {
        // Update font if it changed
        let newFont = NSFont(name: settings.fontName, size: settings.fontSize) ?? NSFont.monospacedSystemFont(ofSize: settings.fontSize, weight: .regular)
        if nsView.terminal.font != newFont {
            nsView.terminal.font = newFont
        }
    }

    func sendCommand(_ command: String) {
        controller.send(text: ":\(command)\n")
    }
}

@MainActor
class NeovimTerminalController: NSObject, ObservableObject, LocalProcessTerminalViewDelegate {
    weak var terminal: LocalProcessTerminalView?
    var onTitleChanged: ((String) -> Void)?

    nonisolated func processTerminated(source: SwiftTerm.TerminalView, exitCode: Int32?) {
    }

    nonisolated func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {
    }

    nonisolated func setTerminalTitle(source: LocalProcessTerminalView, title: String) {
        Task { @MainActor in
            self.onTitleChanged?(title)
        }
    }

    nonisolated func hostCurrentDirectoryUpdate(source: SwiftTerm.TerminalView, directory: String?) {
        // Not needed for our use case
    }

    func send(text: String) {
        terminal?.send(txt: text)
    }
}
