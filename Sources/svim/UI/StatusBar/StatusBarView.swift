import SwiftUI

struct StatusInfo {
    var mode: String = "NORMAL"
    var line: String = "1"
    var column: String = "1"
}

struct StatusBarView: View {
    let statusInfo: StatusInfo
    @ObservedObject var themeManager = ThemeManager.shared

    var modeColor: Color {
        switch statusInfo.mode.uppercased() {
        case "NORMAL": return .blue
        case "INSERT": return .green
        case "VISUAL", "V-LINE", "V-BLOCK": return .orange
        case "COMMAND": return .purple
        case "REPLACE": return .red
        default: return Color(hex: themeManager.currentTheme.colors.statusBar.text)
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Mode indicator
            HStack(spacing: 4) {
                Circle()
                    .fill(modeColor)
                    .frame(width: 8, height: 8)
                Text(statusInfo.mode)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Color(hex: themeManager.currentTheme.colors.statusBar.text))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(modeColor.opacity(0.15))
            .cornerRadius(4)

            Spacer()

            // Cursor position
            HStack(alignment: .center, spacing: 4) {
                Image(systemName: "arrow.up.and.down.text.horizontal")
                    .font(.system(size: 10))
                    .foregroundColor(Color(hex: themeManager.currentTheme.colors.statusBar.text).opacity(0.7))
                Text("Ln \(statusInfo.line), Col \(statusInfo.column)")
                    .font(.system(size: 11))
                    .foregroundColor(Color(hex: themeManager.currentTheme.colors.statusBar.text))
            }
            .padding(.vertical, 2)
        }
        .padding(.horizontal, 12)
        .frame(height: 32)
        .background(Color(hex: themeManager.currentTheme.colors.statusBar.background))
    }
}
