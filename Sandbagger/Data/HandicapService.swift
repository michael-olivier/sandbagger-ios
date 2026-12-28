import Foundation

struct HandicapRecord: Hashable, Sendable {
    struct Round: Identifiable, Hashable, Sendable {
        let id: Int
        let date: Date
        let courseName: String
        let score: Int
        let par: Int
    }

    let index: Double
    /// Lowest index in the last 12 months.
    let lowIndex: Double
    /// Since the last update. Below zero means the golfer is getting better.
    let change: Double
    let roundsThisYear: Int
    let recentRounds: [Round]
}

/// Where handicaps come from. The real GHIN connection will replace the mock.
protocol HandicapService: Sendable {
    func record(for player: Player) -> HandicapRecord
}

/// FAKE handicap data for development. Nothing here comes from GHIN.
struct MockHandicapService: HandicapService {
    func record(for player: Player) -> HandicapRecord {
        let seat = SampleData.everyone.firstIndex(of: player) ?? 0
        let index = SampleData.handicapIndexes[seat % SampleData.handicapIndexes.count]
        let rounds = (0..<5).map { i in
            HandicapRecord.Round(
                id: i,
                date: Calendar.current.date(byAdding: .day, value: -(6 + i * 9), to: .now) ?? .now,
                courseName: i.isMultiple(of: 2) ? "Oakmont Valley GC" : "Pinehurst Links",
                score: 72 + Int(index.rounded()) + [2, 5, -1, 4, 7][(i + seat) % 5],
                par: 72)
        }
        return HandicapRecord(
            index: index, lowIndex: index - Double(seat % 4) * 0.6,
            change: [-0.2, 0.3, 0, -0.5][seat % 4],
            roundsThisYear: 5 + (seat * 7) % 23, recentRounds: rounds)
    }
}
