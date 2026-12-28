import SwiftUI

/// Settings for the moire filter, named after the ones in Figma.
struct Moire {
    /// How many lines fit from top to bottom.
    var lineCount = 40
    /// Size of the ripples.
    var scale = 1.0
    /// Pulls the colors of the lines apart, in points.
    var rgbSplit = 0.0
    /// Moves the rippled lines down, measured in lines.
    var lineOffset = 0.0
    /// Where the ripples spread from.
    var warpOrigin = UnitPoint(x: 0.5, y: 0.5)
}

/// Two sets of lines on top of each other, one straight and one rippled. The shimmer is where they meet.
struct MoireLines: View {
    var settings = Moire()

    var body: some View {
        Canvas { context, size in
            let gap = size.height / Double(settings.lineCount)
            let style = StrokeStyle(lineWidth: gap / 2)
            // White lets the picture through untouched.
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))
            context.blendMode = .multiply
            // Each ink takes away one color of light. Together they are gray.
            let inks: [(Color, Double)] = settings.rgbSplit == 0
                ? [(Color(white: shade), 0)]
                : [(Color(red: shade, green: 1, blue: 1), -settings.rgbSplit),
                   (Color(red: 1, green: shade, blue: 1), 0),
                   (Color(red: 1, green: 1, blue: shade), settings.rgbSplit)]
            for (ink, shift) in inks {
                for isRippled in [false, true] {
                    let lines = path(in: size, gap: gap, isRippled: isRippled).offsetBy(dx: 0, dy: shift)
                    context.stroke(lines, with: .color(ink), style: style)
                }
            }
        }
        .blendMode(.multiply)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// How much light a line lets through.
    var shade = 0.68

    private func path(in size: CGSize, gap: Double, isRippled: Bool) -> Path {
        let origin = CGPoint(x: size.width * settings.warpOrigin.x, y: size.height * settings.warpOrigin.y)
        let wave = size.width * 0.3 * settings.scale
        return Path { path in
            // A few extra lines, so the ripples don't leave a gap at the top or bottom.
            for line in -3..<(settings.lineCount + 3) {
                let base = (Double(line) + 0.5) * gap
                for x in stride(from: 0, through: size.width + 3, by: 3) {
                    var y = base
                    if isRippled {
                        let distance = hypot(x - origin.x, base - origin.y)
                        y += settings.lineOffset * gap + sin(distance / wave * 2 * .pi) * gap * 1.5
                    }
                    let point = CGPoint(x: x, y: y)
                    if x == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
            }
        }
    }
}
