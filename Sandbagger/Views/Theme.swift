import SwiftUI

/// Sandbagger colors. Text pairs are chosen for reading in direct sun.
extension Color {
    static let brandDark = Color(red: 0x1E / 255, green: 0x33 / 255, blue: 0x21 / 255)
    static let brandGreen = Color(red: 0x2D / 255, green: 0x52 / 255, blue: 0x38 / 255)
    /// The next event on Home.
    static let heroGreen = Color(red: 0x14 / 255, green: 0x53 / 255, blue: 0x2D / 255)
    static let brandLime = Color(red: 0xA7 / 255, green: 0xC9 / 255, blue: 0x57 / 255)
    /// Near-black for titles and numbers in league scoring.
    static let ink = Color(white: 0.2)
    /// Holes won, on the scorecard.
    static let wonGreen = Color(red: 0xDD / 255, green: 0xEC / 255, blue: 0xBC / 255)
    /// The + and \u{2212} buttons in league scoring.
    static let stepLime = Color(red: 0x9E / 255, green: 0xCA / 255, blue: 0x40 / 255)
    /// Buttons that erase something. Darker than the system red, to read in the sun.
    static let deleteRed = Color(red: 0xB4 / 255, green: 0x1C / 255, blue: 0x1C / 255)
    static let brandCream = Color(red: 0xF2 / 255, green: 0xE8 / 255, blue: 0xCF / 255)
    static let brandHighlight = Color(red: 0xE5 / 255, green: 0xED / 255, blue: 0xC9 / 255)
    static let pageBackground = Color(red: 0xF9 / 255, green: 0xF4 / 255, blue: 0xF8 / 255)
    static let softText = Color(red: 0x3D / 255, green: 0x52 / 255, blue: 0x38 / 255)
}

extension ShapeStyle where Self == Color {
    static var softText: Color { Color.softText }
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

/// The white button on the large event card.
struct CardButtonStyle: ButtonStyle {
    /// Grows with the text size chosen in iOS Settings.
    @ScaledMetric(relativeTo: .body) private var fontSize = 14

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: fontSize, weight: .bold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 38)
            .foregroundStyle(Color.brandGreen)
            .background(.white, in: .rect(cornerRadius: 10))
            .opacity(configuration.isPressed ? 0.75 : 1)
            // Easier to hit than it looks.
            .padding(.vertical, 11)
            .contentShape(.rect)
    }
}

extension View {
    func card() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
    }

    /// A white (or highlighted) panel with a thin outline, so it stands out from the page.
    func cardSurface(_ fill: Color = .white, cornerRadius: CGFloat = 16) -> some View {
        background(fill, in: .rect(cornerRadius: cornerRadius))
            .overlay { RoundedRectangle(cornerRadius: cornerRadius).stroke(Color.brandDark.opacity(0.18)) }
    }
}

/// Large, clearly marked choices, used where a small segmented control would be hard to read.
struct ChoicePicker<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    @Binding var selection: Value
    var columns = 2
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let count = typeSize.isAccessibilitySize ? 1 : columns
        LazyVGrid(columns: Array(repeating: GridItem(spacing: 10), count: count), spacing: 10) {
            ForEach(options, id: \.value) { option in
                let isSelected = option.value == selection
                Button { selection = option.value } label: {
                    Text(option.title)
                        .font(.headline)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .padding(.horizontal, 6)
                        .foregroundStyle(isSelected ? .white : Color.brandGreen)
                        .background(isSelected ? Color.brandGreen : .white, in: .rect(cornerRadius: 14))
                        .overlay { RoundedRectangle(cornerRadius: 14).stroke(Color.brandGreen, lineWidth: 1.5) }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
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
