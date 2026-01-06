import SwiftUI
import AppKit

struct FilePickerView: View {
    @ObservedObject var viewModel: FilePickerViewModel
    @Binding var isPresented: Bool
    @State private var selectedIndex = 0
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Search field
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.system(size: 16))

                TextField("Search files...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .focused($isSearchFocused)
                    .onChange(of: viewModel.searchText) { _ in
                        viewModel.updateFilteredFiles()
                        selectedIndex = 0
                    }
                    .onSubmit {
                        selectCurrentFile()
                    }

                if !viewModel.searchText.isEmpty {
                    Button(action: {
                        viewModel.searchText = ""
                        selectedIndex = 0
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                            .font(.system(size: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            // File list
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(viewModel.filteredFiles.enumerated()), id: \.element.id) { index, file in
                            FilePickerRow(
                                file: file,
                                isSelected: index == selectedIndex,
                                searchText: viewModel.searchText
                            )
                            .id(index)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedIndex = index
                                selectCurrentFile()
                            }
                        }
                    }
                    .id(viewModel.updateTrigger)
                }
                .frame(maxHeight: 400)
                .onChange(of: selectedIndex) { newIndex in
                    withAnimation {
                        proxy.scrollTo(newIndex, anchor: .center)
                    }
                }
            }
        }
        .frame(width: 600)
        .background(
            KeyboardEventHandler(
                onUpArrow: {
                    if selectedIndex > 0 {
                        selectedIndex -= 1
                    }
                },
                onDownArrow: {
                    if selectedIndex < viewModel.filteredFiles.count - 1 {
                        selectedIndex += 1
                    }
                }
            )
        )
        .background(Color(nsColor: .windowBackgroundColor))
        .cornerRadius(8)
        .shadow(radius: 20)
        .onAppear {
            // Reset search state and focus
            viewModel.reset()
            selectedIndex = 0
            isSearchFocused = true

            Task {
                await viewModel.loadFiles()
            }
        }
    }

    private func selectCurrentFile() {
        guard selectedIndex < viewModel.filteredFiles.count else { return }
        let file = viewModel.filteredFiles[selectedIndex]
        viewModel.selectFile(file)
        isPresented = false
    }
}

struct FilePickerRow: View {
    let file: FilePickerItem
    let isSelected: Bool
    let searchText: String

    var body: some View {
        HStack(spacing: 8) {
            // File icon
            let icon = FileIcon.icon(for: file.name, isDirectory: false)
            Image(systemName: icon.symbolName)
                .foregroundColor(icon.color)
                .font(.system(size: 16))
                .frame(width: 20)

            // File name
            Text(file.name)
                .font(.system(size: 13))
                .foregroundColor(.primary)

            Spacer()

            // Relative path
            Text(file.relativePath)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
        .contentShape(Rectangle())
    }
}

// Keyboard event handler using NSViewRepresentable
struct KeyboardEventHandler: NSViewRepresentable {
    let onUpArrow: () -> Void
    let onDownArrow: () -> Void

    func makeNSView(context: Context) -> KeyEventView {
        let view = KeyEventView()
        view.onUpArrow = onUpArrow
        view.onDownArrow = onDownArrow
        return view
    }

    func updateNSView(_ nsView: KeyEventView, context: Context) {
        nsView.onUpArrow = onUpArrow
        nsView.onDownArrow = onDownArrow
    }

    class KeyEventView: NSView {
        var onUpArrow: (() -> Void)?
        var onDownArrow: (() -> Void)?
        var monitor: Any?

        override var acceptsFirstResponder: Bool { true }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()

            if window != nil {
                // Add local event monitor
                monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                    guard let self = self else { return event }

                    if event.keyCode == 126 { // Up arrow
                        DispatchQueue.main.async {
                            self.onUpArrow?()
                        }
                        return nil
                    } else if event.keyCode == 125 { // Down arrow
                        DispatchQueue.main.async {
                            self.onDownArrow?()
                        }
                        return nil
                    }
                    return event
                }
            } else {
                // Remove monitor when view is removed from window
                if let monitor = monitor {
                    NSEvent.removeMonitor(monitor)
                    self.monitor = nil
                }
            }
        }

        deinit {
            if let monitor = monitor {
                NSEvent.removeMonitor(monitor)
            }
        }
    }
}
