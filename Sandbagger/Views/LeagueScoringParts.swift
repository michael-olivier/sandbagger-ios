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
                Text(title).font(.title3.bold()).lineLimit(2).minimumScaleFactor(0.6)
                Text(format.title).font(.caption)
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            circle("rules", label: "Rules", color: .white, fill: .heroGreen, action: onRules)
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
            Text("Hole \(number)").font(.title2.bold())
            Text(par).font(.callout)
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
            .font(.callout.weight(.medium))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(Color(red: 0x37 / 255, green: 0x37 / 255, blue: 0x37 / 255))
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
                    Text(player.firstName).font(.title3.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    MatchDots(outcomes: outcomes, current: current)
                    if received > 0 {
                        Text(received == 1 ? "Gets a stroke" : "Gets \(received) strokes")
                            .font(.footnote.weight(.semibold)).foregroundStyle(Color.heroGreen)
                            .lineLimit(1).minimumScaleFactor(0.8)
                            .accessibilityLabel("\(player.firstName) gets \(received == 1 ? "a stroke" : "\(received) strokes")")
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                step("minus", by: -1, isOff: strokes <= 1, label: "One less stroke for \(player.name)")
                Text("\(strokes)")
                    .font(.system(size: 36, weight: .bold))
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
                .background(Color.stepLime, in: .rect(cornerRadius: 8))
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

/// One dot per hole: green for won, an X for lost, gray for tied or being played, empty for still to come.
struct MatchDots: View {
    let outcomes: [Scoring.HoleOutcome]
    let current: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(outcomes.indices, id: \.self) { index in
                dot(outcomes[index], isCurrent: index == current).frame(width: 8, height: 8)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(summary)
    }

    @ViewBuilder private func dot(_ outcome: Scoring.HoleOutcome, isCurrent: Bool) -> some View {
        switch outcome {
        case .won: Circle().fill(Color.heroGreen)
        case .lost: Image(systemName: "xmark").font(.system(size: 7, weight: .black)).foregroundStyle(Color(white: 0.6))
        case .tied, .played: Circle().fill(Self.gray)
        case .notPlayed:
            if isCurrent { Circle().fill(Self.gray) } else { Circle().strokeBorder(Self.gray) }
        }
    }

    private static let gray = Color(white: 0.85)

    private var summary: String {
        func count(_ outcome: Scoring.HoleOutcome) -> Int { outcomes.count { $0 == outcome } }
        if count(.won) + count(.lost) + count(.tied) == 0 { return "\(count(.played)) holes played" }
        return "Holes won \(count(.won)), lost \(count(.lost)), tied \(count(.tied))"
    }
}
