import SwiftUI

/// "Good Afternoon, Michael!" with the golfer's avatar. Tapping it switches demo golfers.
struct WelcomeHeader: View {
    let onTap: () -> Void
    @Environment(LeagueStore.self) private var store

    var body: some View {
        if Features.demoProfiles {
            Button(action: onTap) { content }
                .buttonStyle(.plain)
                .accessibilityLabel("\(greeting) Change demo profile")
                .accessibilityIdentifier("changeProfile")
        } else {
            content.accessibilityElement(children: .combine)
        }
    }

    private var greeting: String { "\(Greeting.text(at: .now)), \(store.me.firstName)!" }

    private var content: some View {
        HStack(spacing: 12) {
            Text(greeting).font(.title2.bold()).multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            Avatar(player: store.me, size: 48)
        }
        .frame(minHeight: 60)
        .contentShape(.rect)
    }
}

enum Greeting {
    static func text(at date: Date, calendar: Calendar = .current) -> String {
        switch calendar.component(.hour, from: date) {
        case 4..<12: "Good Morning"
        case 12..<17: "Good Afternoon"
        default: "Good Evening"
        }
    }
}

/// A golfer's photo in a circle. Anyone without one, such as someone who just signed up, gets their initials.
struct Avatar: View {
    let player: Player
    var size: CGFloat = 36

    private static let looks: [(fill: Color, text: Color)] = [
        (.brandGreen, .white), (.brandLime, .brandDark), (.brandCream, .brandDark), (.brandDark, .white),
    ]

    var body: some View {
        Group {
            // STAND-IN photos for the sample golfers. See docs/AVATARS.md.
            if let photo = UIImage(named: "Avatars/\(player.id)") {
                Image(uiImage: photo).resizable().scaledToFill()
            } else {
                initials
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .accessibilityHidden(true)
    }

    private var initials: some View {
        // Not `hashValue`, which changes every time the app starts.
        let look = Self.looks[player.id.unicodeScalars.reduce(0) { $0 + Int($1.value) } % Self.looks.count]
        return Text(player.initials.prefix(2).uppercased())
            .font(.system(size: size * 0.36, weight: .bold))
            .foregroundStyle(look.text)
            .frame(width: size, height: size)
            .background(look.fill)
    }
}

/// Handicap, last round and next round, side by side. They scroll sideways when they don't fit.
struct StatCards: View {
    @Environment(LeagueStore.self) private var store

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 12) {
                handicap
                lastRound
                nextRound
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16)
            .padding(.vertical, 1) // keeps the outline from being cut off
        }
        .scrollIndicators(.hidden)
        .padding(.horizontal, -16)
    }

    @ViewBuilder private var handicap: some View {
        if let record = store.handicaps[store.currentUserID] {
            card("HANDICAP", icon: "handicap", value: record.index.formatted(.number.precision(.fractionLength(1)))) {
                change(record.change)
            }
        } else {
            card("HANDICAP", icon: "handicap", value: "–") { Text("None yet") }
        }
    }

    @ViewBuilder private func change(_ amount: Double) -> some View {
        let size = abs(amount).formatted(.number.precision(.fractionLength(1)))
        if amount == 0 {
            Text("No change")
        } else {
            HStack(spacing: 4) {
                Image(amount < 0 ? "StatIcons/down" : "StatIcons/up").resizable().frame(width: 20, height: 20)
                Text(size)
            }
            .fontWeight(.bold)
            .accessibilityElement()
            .accessibilityLabel(amount < 0 ? "Down \(size)" : "Up \(size)")
        }
    }

    @ViewBuilder private var lastRound: some View {
        if let round = store.lastRound {
            card("LAST ROUND", icon: "clock", value: "\(round.score)") { Text(Self.day(round.date)) }
        } else {
            card("LAST ROUND", icon: "clock", value: "–") { Text("None yet") }
        }
    }

    @ViewBuilder private var nextRound: some View {
        if let event = store.nextRound {
            card("NEXT ROUND", icon: "clock", value: Self.weekday(event.date)) { Text(Self.day(event.date)) }
        } else {
            card("NEXT ROUND", icon: "clock", value: "–") { Text("None yet") }
        }
    }

    private static func weekday(_ date: Date) -> String {
        Calendar.current.isDateInToday(date) ? "Today" : date.formatted(.dateTime.weekday(.abbreviated)) + "."
    }

    /// "18 December"
    private static func day(_ date: Date) -> String {
        "\(Calendar.current.component(.day, from: date)) \(date.formatted(.dateTime.month(.wide)))"
    }

    private func card(_ title: String, icon: String, value: String, @ViewBuilder detail: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image("StatIcons/\(icon)").resizable().frame(width: 20, height: 20)
                    .foregroundStyle(Color.brandLime).accessibilityHidden(true)
                Text(title).font(.footnote.weight(.medium)).foregroundStyle(.softText)
            }
            Text(value).font(.largeTitle.bold()).monospacedDigit()
            detail().font(.subheadline).foregroundStyle(.softText)
        }
        .fixedSize()
        .padding(16)
        .frame(minWidth: 124, maxHeight: .infinity, alignment: .topLeading)
        .cardSurface(cornerRadius: 24)
        .accessibilityElement(children: .combine)
    }
}
