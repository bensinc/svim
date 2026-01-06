import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var themeManager = ThemeManager.shared
    @Environment(\.dismiss) var dismiss

    var onFontChanged: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Settings")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
            }
            .padding()

            Divider()

            // Settings content
            Form {
                Section(header: Text("Theme")) {
                    Picker("Theme", selection: $themeManager.currentTheme) {
                        ForEach(themeManager.availableThemes) { theme in
                            Text(theme.name).tag(theme)
                        }
                    }
                    .pickerStyle(.menu)
                    .onChange(of: themeManager.currentTheme) { newTheme in
                        themeManager.selectTheme(newTheme)
                    }
                }

                Section(header: Text("Editor Font")) {
                    Picker("Font", selection: $settings.fontName) {
                        ForEach(AppSettings.availableFonts, id: \.self) { font in
                            Text(font).tag(font)
                        }
                    }
                    .pickerStyle(.menu)
                    .onChange(of: settings.fontName) { _ in
                        onFontChanged()
                    }

                    HStack {
                        Text("Size")
                        Spacer()
                        Stepper(
                            value: $settings.fontSize,
                            in: 8...24,
                            step: 1
                        ) {
                            Text("\(Int(settings.fontSize)) pt")
                                .frame(width: 50, alignment: .trailing)
                        }
                        .onChange(of: settings.fontSize) { _ in
                            onFontChanged()
                        }
                    }
                }

                Section(header: Text("Scrolling")) {
                    Toggle("Natural scrolling", isOn: $settings.naturalScrolling)
                    Text("When enabled, scrolling down moves content down (like on trackpads). When disabled, scrolling down moves content up (traditional).")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .formStyle(.grouped)

            Spacer()

            // Footer
            HStack {
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .frame(minWidth: 450, maxWidth: 600, minHeight: 300)
        .fixedSize(horizontal: false, vertical: true)
    }
}
