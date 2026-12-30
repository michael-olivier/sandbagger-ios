import SwiftUI

/// The gradient mesh behind the next event on Home: six greens that blend into each other.
/// Drawn the way Figma draws it, where the nearest colors count the most.
struct CardGradient: View {
    /// Places are fractions of the card, as in Figma.
    private static let spots: [(place: UnitPoint, color: Color)] = [
        (UnitPoint(x: 0.17, y: 0.15), .secondary300), // Pale Green
        (UnitPoint(x: 0.6943, y: 0.1538), .secondary400), // Lime
        (UnitPoint(x: 0.85, y: 0.44), .secondary500), // Leaf
        (UnitPoint(x: 0.4165, y: 0.5466), .secondary600), // Olive
        (UnitPoint(x: 0.19, y: 0.79), .primary400), // Forest
        (UnitPoint(x: 0.84, y: 0.86), .primary500), // Deep Forest
    ]
    private static let columns = 16, rows = 18

    @Environment(\.self) private var environment

    var body: some View {
        GeometryReader { card in
            let grid = (0..<Self.rows).flatMap { row in
                (0..<Self.columns).map { UnitPoint(x: Double($0) / Double(Self.columns - 1), y: Double(row) / Double(Self.rows - 1)) }
            }
            let spots = Self.spots.map { ($0.place, $0.color.resolve(in: environment)) }
            MeshGradient(
                width: Self.columns, height: Self.rows,
                points: grid.map { [Float($0.x), Float($0.y)] },
                colors: grid.map { Self.blend(spots, at: $0, in: card.size) })
        }
        .accessibilityHidden(true)
    }

    private static func blend(_ spots: [(UnitPoint, Color.Resolved)], at point: UnitPoint, in size: CGSize) -> Color {
        var red = 0.0, green = 0.0, blue = 0.0, total = 0.0
        for (place, color) in spots {
            let distance = hypot((point.x - place.x) * size.width, (point.y - place.y) * size.height)
            let weight = 1 / pow(max(distance, 1), 3)
            red += weight * Double(color.red)
            green += weight * Double(color.green)
            blue += weight * Double(color.blue)
            total += weight
        }
        return Color(red: red / total, green: green / total, blue: blue / total)
    }
}
