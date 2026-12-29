import SwiftUI

/// Back, the league's name and the rules, across the top of league scoring.
struct LeagueScoringHeader: View {
    let title: String
    let format: LeagueFormat
    let onBack: () -> Void
    let onRules: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            circle("back", label: "Back", color: .ink, fill: .white, action: onBack)
            VStack(spacing: 2) {
                Text(title).font(.body1Bold).lineLimit(2).minimumScaleFactor(0.6)
                Text(format.title).font(.smallPrint)
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            circle("rules", label: "Rules", color: .white, fill: .brandGreen, action: onRules)
        }
        // The buttons take up more room than their circles, so this lines the circles up with the cards.
        .padding(.horizontal, 12)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1) // keeps room for the scores
        .background(Color.pageBackground)
    }

    private func circle(
        _ icon: String, label: String, color: Color, fill: Color, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image("ScoreIcons/\(icon)").resizable().frame(width: 18, height: 18)
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(fill, in: .circle)
                .frame(width: 60, height: 60)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// The hole being scored, between a button for the one before and one for the next.
struct HoleSwitcher: View {
    let number: Int
    let par: String
    /// `nil` on the first hole.
    let previous: Int?
    /// `nil` when only the review is left.
    let next: Int?
    let onPrevious: () -> Void
    let onNext: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize >= .xxLarge {
            VStack(spacing: 10) {
                title
                HStack(spacing: 10) {
                    if previous != nil { previousButton }
                    nextButton
                }
            }
        } else {
            HStack(spacing: 8) {
                // On the first hole this only keeps the title in the middle.
                previousButton.opacity(previous == nil ? 0 : 1).disabled(previous == nil).accessibilityHidden(previous == nil)
                title.layoutPriority(1)
                nextButton
            }
        }
    }

    private var title: some View {
        VStack(spacing: 0) {
            Text("Hole \(number)").font(.heading3)
            Text(par).font(.body2)
        }
        .foregroundStyle(Color.ink)
        .fixedSize()
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var previousButton: some View {
        Button(action: onPrevious) {
            HStack(spacing: 8) {
                arrow("previous")
                Text("Hole \(previous ?? 1)")
            }
        }
        .buttonStyle(HoleButtonStyle(edge: .leading))
        .accessibilityLabel("Back to Hole \(previous ?? 1)")
    }

    private var nextButton: some View {
        Button(action: onNext) {
            HStack(spacing: 8) {
                Text(next.map { "Hole \($0)" } ?? "Review")
                arrow("next")
            }
        }
        .buttonStyle(HoleButtonStyle(edge: .trailing))
        .accessibilityLabel(next.map { "Go to Hole \($0)" } ?? "Review Scores")
    }

    private func arrow(_ name: String) -> some View {
        Image("ScoreIcons/\(name)").resizable().frame(width: 16, height: 16)
    }
}

/// Just the words and an arrow, lined up with the edge of the cards.
private struct HoleButtonStyle: ButtonStyle {
    let edge: Alignment
    @Environment(\.dynamicTypeSize) private var typeSize

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body2Medium)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(Color.ink)
            .frame(minWidth: 105, maxWidth: typeSize >= .xxLarge ? .infinity : nil, minHeight: 40, alignment: edge)
            .opacity(configuration.isPressed ? 0.5 : 1)
            // Easier to hit than it looks.
            .padding(.vertical, 10)
            .contentShape(.rect)
    }
}

/// A golfer, how their match is going, and one button on each side of the score.
struct LeagueStrokeRow: View {
    let player: Player
    let outcomes: [Scoring.HoleOutcome]
    /// The hole on screen, counted from 0.
    let current: Int
    /// Handicap strokes this golfer gets on this hole.
    let received: Int
    let maximum: Int
    @Binding var strokes: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 0))
        layout {
            HStack(spacing: 8) {
                Avatar(player: player, size: 40)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(player.firstName).font(.body1Bold).lineLimit(1).minimumScaleFactor(0.7)
                        StrokeDots(count: received, name: player.firstName)
                    }
                    MatchDots(outcomes: outcomes, current: current)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                step("minus", by: -1, isOff: strokes <= 1, label: "One less stroke for \(player.name)")
                Text("\(strokes)")
                    .font(.interFixed(36, .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color.ink)
                    .frame(minWidth: 32)
                    .accessibilityLabel("\(player.name), \(strokes) strokes")
                step("plus", by: 1, isOff: strokes >= maximum, label: "One more stroke for \(player.name)")
            }
        }
        .padding(.leading, 25)
        .padding(.trailing, 17)
        .padding(.vertical, 12)
        .frame(minHeight: 92) // the same with or without a stroke, so the buttons stay put
        .cardSurface(cornerRadius: 24)
        .sensoryFeedback(.selection, trigger: strokes)
    }

    private func step(_ symbol: String, by amount: Int, isOff: Bool, label: String) -> some View {
        Button { strokes += amount } label: {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Color.brandLime, in: .rect(cornerRadius: 8))
                .opacity(isOff ? 0.35 : 1)
                // Easier to hit than it looks.
                .frame(width: 56, height: 64)
                .contentShape(.rect)
        }
        .buttonStyle(StepButtonStyle())
        .disabled(isOff)
        .accessibilityLabel(label)
    }
}

/// Leaves the faded look to the button itself. The plain style would fade it a second time.
private struct StepButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// One lime dot beside a golfer's name for each handicap stroke they get. More than five are hard to count at a glance,
/// so those show as one dot and a number.
struct StrokeDots: View {
    let count: Int
    let name: String
    /// Beside the scorecard's small print.
    var isSmall = false
    @ScaledMetric(relativeTo: .title3) private var regular = 6.0
    @ScaledMetric(relativeTo: .caption) private var small = 4.0
    private var size: Double { isSmall ? small : regular }

    var body: some View {
        if count > 0 {
            HStack(spacing: size * 0.35) {
                ForEach(0..<(count > 5 ? 1 : count), id: \.self) { _ in Circle().fill(Color.brandLime).frame(width: size, height: size) }
                if count > 5 { Text("\(count)").font(isSmall ? .smallPrintBold : .body2Bold) }
            }
            .foregroundStyle(Color.ink)
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isStaticText)
            .accessibilityLabel("\(name) gets \(count == 1 ? "a stroke" : "\(count) strokes")")
        }
    }
}

/// One circle per hole: a green check for won, a red X for lost, a gray dash for tied, empty for still to come.
/// The hole being played, and holes with nobody to play against, are filled in gray.
struct MatchDots: View {
    let outcomes: [Scoring.HoleOutcome]
    let current: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(outcomes.indices, id: \.self) { index in
                dot(outcomes[index], isCurrent: index == current).frame(width: 9, height: 9)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(summary)
    }

    @ViewBuilder private func dot(_ outcome: Scoring.HoleOutcome, isCurrent: Bool) -> some View {
        switch outcome {
        case .won: mark("checkmark", .successIcon)
        case .lost: mark("xmark", .errorIcon)
        case .tied: mark("minus", .quietIcon)
        case .played: Circle().fill(Color.quietIcon)
        case .notPlayed:
            if isCurrent { Circle().fill(Color.quietIcon) } else { Circle().strokeBorder(Color.quietIcon) }
        }
    }

    private func mark(_ symbol: String, _ color: Color) -> some View {
        Circle().strokeBorder(color)
            .overlay { Image(systemName: symbol).font(.system(size: 5, weight: .black)).foregroundStyle(color) }
    }

    private var summary: String {
        func count(_ outcome: Scoring.HoleOutcome) -> Int { outcomes.count { $0 == outcome } }
        if count(.won) + count(.lost) + count(.tied) == 0 { return "\(count(.played)) holes played" }
        return "Holes won \(count(.won)), lost \(count(.lost)), tied \(count(.tied))"
    }
}
