import SwiftUI

/// The colors in the Sandbagger design system in Figma, by the names they have there.
extension Color {
    static let primary900 = Color(hex: 0x112E1C)
    static let primary800 = Color(hex: 0x163E25)
    static let primary700 = Color(hex: 0x1C4D2F)
    static let primary600 = Color(hex: 0x1E5232)
    static let primary500 = Color(hex: 0x215D38)
    static let primary400 = Color(hex: 0x25673E)
    static let primary300 = Color(hex: 0xBBD0C3)
    static let primary200 = Color(hex: 0xDEE8E2)
    static let primary100 = Color(hex: 0xE9F0EC)

    static let secondary900 = Color(hex: 0x475B1D)
    static let secondary800 = Color(hex: 0x5F7926)
    static let secondary700 = Color(hex: 0x779830)
    static let secondary600 = Color(hex: 0x7EA233)
    static let secondary500 = Color(hex: 0x8EB63A)
    static let secondary400 = Color(hex: 0x9ECA40)
    static let secondary300 = Color(hex: 0xE1EFC4)
    static let secondary200 = Color(hex: 0xF0F7E2)
    static let secondary100 = Color(hex: 0xF5FAEC)

    static let neutral900 = Color(hex: 0x191919)
    static let neutral800 = Color(hex: 0x212121)
    static let neutral700 = Color(hex: 0x292929)
    static let neutral600 = Color(hex: 0x2C2C2C)
    static let neutral500 = Color(hex: 0x323232)
    static let neutral400 = Color(hex: 0x373737)
    static let neutral300 = Color(hex: 0xC1C1C1)
    static let neutral200 = Color(hex: 0xE1E1E1)
    static let neutral100 = Color(hex: 0xF9F9F9)

    static let successText = Color(hex: 0x224124), successIcon = Color(hex: 0x9ECA40), successFill = Color(hex: 0xEBF4D7)
    static let warningText = Color(hex: 0x826219), warningIcon = Color(hex: 0xEEB52F), warningFill = Color(hex: 0xFBEDCD)
    static let errorText = Color(hex: 0x92352B), errorIcon = Color(hex: 0xE05242), errorFill = Color(hex: 0xF8D5D2)
    static let infoText = Color(hex: 0x195278), infoIcon = Color(hex: 0x3195D8), infoFill = Color(hex: 0xCEE6F6)
    static let quietText = Color(hex: 0x6A6262), quietIcon = Color(hex: 0xC1C1C1), quietFill = Color(hex: 0xF0F0F0)

    private init(hex: Int) {
        self.init(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// What each color is for. Screens use these, so a color changes in one place.
extension Color {
    /// Titles and words.
    static let brandDark = primary900
    /// Main buttons, links and anything selected.
    static let brandGreen = primary500
    /// Date blocks and the + and \u{2212} buttons.
    static let brandLime = secondary400
    /// Handicap strokes, and holes won while scoring.
    static let strokeGreen = primary400
    /// Titles and numbers in league scoring.
    static let ink = neutral400
    /// Holes won, on the scorecard.
    static let wonGreen = secondary300
    /// Buttons that erase something.
    static let deleteRed = errorText
    /// The golfer using the phone, or whatever is chosen, in a list.
    static let brandHighlight = successFill
    static let pageBackground = neutral100
    /// First, second and third place. Not in Figma's palette yet.
    static let gold = Color(hex: 0xC2921A), silver = Color(hex: 0x87919A), bronze = Color(hex: 0xB9733A)
    static let outline = neutral200
    /// Details and hints. Darker than the gray on the Figma cards, which is too faint to read in the sun.
    static let softText = quietText
}

/// The text styles in the Sandbagger design system, all in Inter.
/// Body 1 is 18 in Figma, which looked big on a phone, so here it is 16 and stands out by weight. Figma's headings (60, 48 and 40) are sized for a big screen, so these are smaller, down to the 24 on its cards.
/// Every style grows with the text size chosen in iOS Settings.
extension Font {
    /// The title at the top of each tab.
    static let pageTitle = inter(32, .bold, .largeTitle)
    static let heading1 = inter(34, .bold, .largeTitle)
    static let heading2 = inter(28, .bold, .title)
    static let heading3 = inter(24, .semibold, .title2)
    static let body1 = inter(16, .medium, .body)
    static let body1Bold = inter(16, .bold, .body)
    static let body2 = inter(16, .regular, .body)
    static let body2Medium = inter(16, .medium, .body)
    static let body2Bold = inter(16, .semibold, .body)
    /// Not in Figma's list, but used on its cards.
    static let caption = inter(14, .regular, .footnote)
    static let captionMedium = inter(14, .medium, .footnote)
    /// The scorecard, where nine holes have to fit side by side.
    static let smallPrint = inter(12, .regular, .caption)
    static let smallPrintBold = inter(12, .semibold, .caption)

    private static func inter(_ size: CGFloat, _ weight: Weight, _ style: TextStyle) -> Font {
        custom("Inter", size: size, relativeTo: style).weight(weight)
    }

    /// The big score numbers and initials, which stay the size of what holds them.
    static func interFixed(_ size: CGFloat, _ weight: Weight) -> Font { custom("Inter", fixedSize: size).weight(weight) }
}

/// The titles iOS draws at the top of each screen.
@MainActor enum BarTitles {
    /// Runs once, the first time it is read.
    static let useInter: Void = {
        func font(_ size: CGFloat, _ weight: UIFont.Weight, _ style: UIFont.TextStyle) -> UIFont {
            let descriptor = UIFontDescriptor(fontAttributes: [
                .family: "Inter", .traits: [UIFontDescriptor.TraitKey.weight: weight],
            ])
            return UIFontMetrics(forTextStyle: style).scaledFont(for: UIFont(descriptor: descriptor, size: size))
        }
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: font(32, .bold, .largeTitle), .foregroundColor: UIColor(Color.neutral900)]
        bar.titleTextAttributes = [.font: font(16, .semibold, .headline), .foregroundColor: UIColor(Color.neutral900)]
    }()
}

extension ShapeStyle where Self == Color {
    static var softText: Color { Color.softText }
}

/// The main action on a screen: full width and hard to miss. Primary is green, secondary is white.
/// Taller than Figma's 48, so it is easy to hit with a glove on.
struct BigButtonStyle: ButtonStyle {
    var isPrimary = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body1)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 60)
            .buttonSurface(isPrimary: isPrimary, isPressed: configuration.isPressed)
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(.rect)
    }
}

/// Figma's small button, for cards with more than one: 32 tall.
struct SmallButtonStyle: ButtonStyle {
    /// Above and below, it can be tapped this far outside what shows.
    static let extraReach: CGFloat = 8
    var isPrimary = true
    /// Fills the row, or is only as wide as its words.
    var isWide = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.captionMedium)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: isWide ? .infinity : nil, minHeight: 32)
            .buttonSurface(isPrimary: isPrimary, isPressed: configuration.isPressed)
            .opacity(isEnabled ? 1 : 0.4)
            .padding(.vertical, Self.extraReach)
            .contentShape(.rect)
    }
}

/// The white button on the large event card.
struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body2Medium)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 40)
            .buttonSurface(isPrimary: false, isPressed: configuration.isPressed)
            // Easier to hit than it looks.
            .padding(.vertical, 10)
            .contentShape(.rect)
    }
}

extension View {
    func card() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
    }

    /// Figma's button colors. The ends are round until large text needs more than one line.
    func buttonSurface(isPrimary: Bool, isPressed: Bool = false) -> some View {
        foregroundStyle(isPrimary ? .white : Color.neutral900)
            .background(
                isPrimary ? (isPressed ? Color.primary800 : .brandGreen) : (isPressed ? .neutral200 : .white),
                in: .rect(cornerRadius: 30))
            .overlay { if !isPrimary { RoundedRectangle(cornerRadius: 30).strokeBorder(Color.outline) } }
    }

    /// A box to type in.
    func inputSurface() -> some View {
        font(.body1)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .cardSurface(cornerRadius: 8)
    }

    /// A white (or highlighted) panel with a thin outline, so it stands out from the page.
    func cardSurface(_ fill: Color = .white, cornerRadius: CGFloat = 24) -> some View {
        background(fill, in: .rect(cornerRadius: cornerRadius))
            .overlay { RoundedRectangle(cornerRadius: cornerRadius).strokeBorder(Color.outline) }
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
                        .font(.body2Medium)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .padding(.horizontal, 6)
                        .buttonSurface(isPrimary: isSelected)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

/// Two or three views of the same page, in one box. For larger sets of choices use `ChoicePicker`.
struct TabStrip<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    @Binding var selection: Value
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // The largest text sizes need a full row each.
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            ForEach(options, id: \.value) { option in
                let isSelected = option.value == selection
                Button { selection = option.value } label: {
                    Text(option.title)
                        .font(.body2Medium)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(isSelected ? .white : Color.neutral900)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(isSelected ? Color.brandGreen : .clear, in: .rect(cornerRadius: 6))
                        .padding(4)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .cardSurface(cornerRadius: 8)
    }
}

/// A titled list on one card, with a line between the rows.
struct ListCard<Item: Identifiable, Row: View>: View {
    let title: String
    var note: String?
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body2Bold).accessibilityAddTraits(.isHeader)
                if let note { Text(note).font(.caption).foregroundStyle(.softText) }
            }
            VStack(spacing: 0) {
                ForEach(items) { item in
                    if item.id != items.first?.id { Divider().padding(.horizontal, 16) }
                    row(item)
                }
            }
            .background(.white)
            .clipShape(.rect(cornerRadius: 24))
            .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.outline) }
        }
        .padding(.top, 8)
    }
}

extension View {
    /// The space around one row of a `ListCard`.
    func listRow() -> some View {
        padding(.horizontal, 16).padding(.vertical, 12).frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
    }
}

/// A row that opens something, with an arrow to say so.
struct RowButtonStyle: ButtonStyle {
    /// The golfer using the phone.
    var isMine = false
    /// Something is still needed from them. Shown instead of the green, and always with words that say what.
    var needsAttention = false

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.label.frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right").font(.captionMedium).foregroundStyle(.softText).accessibilityHidden(true)
        }
        .listRow()
        .background(configuration.isPressed ? Color.neutral200 : needsAttention ? .warningFill : isMine ? .brandHighlight : .white)
        .contentShape(.rect)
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
        .font(.body2)
    }
}
