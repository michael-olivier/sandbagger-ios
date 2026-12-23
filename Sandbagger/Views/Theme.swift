import SwiftUI

/// Sandbagger colors. Text pairs are chosen for reading in direct sun.
extension Color {
    static let brandDark = Color(red: 0x1E / 255, green: 0x33 / 255, blue: 0x21 / 255)
    static let brandGreen = Color(red: 0x2D / 255, green: 0x52 / 255, blue: 0x38 / 255)
    static let brandLime = Color(red: 0xA7 / 255, green: 0xC9 / 255, blue: 0x57 / 255)
    static let brandCream = Color(red: 0xF2 / 255, green: 0xE8 / 255, blue: 0xCF / 255)
    static let brandHighlight = Color(red: 0xE5 / 255, green: 0xED / 255, blue: 0xC9 / 255)
    static let pageBackground = Color(red: 0xFA / 255, green: 0xF9 / 255, blue: 0xF3 / 255)
    static let softText = Color(red: 0x3D / 255, green: 0x52 / 255, blue: 0x38 / 255)
}

/// The main action on a screen: full width and hard to miss.
struct BigButtonStyle: ButtonStyle {
    var isPrimary = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.bold())
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 64)
            .padding(.horizontal, 12)
            .foregroundStyle(isPrimary ? .white : Color.brandGreen)
            .background(isPrimary ? Color.brandGreen : .white, in: .rect(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).stroke(Color.brandGreen, lineWidth: 2) }
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .contentShape(.rect)
    }
}

extension View {
    func card() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: .rect(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).stroke(Color.brandDark.opacity(0.18)) }
    }
}

/// A scrolling page with the standard background and spacing.
struct Page<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) { content }
                .padding(16)
        }
        .background(Color.pageBackground)
        .foregroundStyle(Color.brandDark)
    }
}
