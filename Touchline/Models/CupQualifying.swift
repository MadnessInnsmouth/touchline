//
//  CupQualifying.swift
//  Touchline
//
//  FA Cup qualifying: when a national cup has more clubs than its rounds can
//  hold (England's non-league sides), the smallest clubs play off for the
//  last places in the First Round before the season starts. The ties are
//  settled at once, and the results go to the News (and to the manager's
//  inbox when his own club is involved).
//

import Foundation

extension GameState {

    /// How strong a club is for a quick qualifying tie: its best players.
    private func qualifyingStrength(_ club: Club) -> Double {
        let best = club.players.map(\.overall).sorted(by: >).prefix(14)
        guard !best.isEmpty else { return 40 }
        return Double(best.reduce(0, +)) / Double(best.count)
    }

    /// A believable score for a one-off tie between two clubs.
    private func qualifyingScore(_ home: Club, _ away: Club) -> (home: Int, away: Int, pens: (Int, Int)?) {
        let gap = (qualifyingStrength(home) + 1.5 - qualifyingStrength(away)) / 10
        func goals(_ mean: Double) -> Int {
            // Poisson by multiplication.
            let limit = exp(-max(0.1, mean))
            var k = 0, p = 1.0
            repeat { k += 1; p *= Double.random(in: 0..<1) } while p > limit
            return k - 1
        }
        let h = goals(1.35 * exp(gap * 0.9))
        let a = goals(1.15 * exp(-gap * 0.9))
        if h != a { return (h, a, nil) }
        // Level: replays are long gone, so penalties.
        var ph = 0, pa = 0
        for _ in 0..<5 {
            if Double.random(in: 0..<1) < 0.75 { ph += 1 }
            if Double.random(in: 0..<1) < 0.75 { pa += 1 }
        }
        while ph == pa {
            if Double.random(in: 0..<1) < 0.75 { ph += 1 }
            if Double.random(in: 0..<1) < 0.75 { pa += 1 }
        }
        return (h, a, (ph, pa))
    }

    /// Cuts `seeded` (strongest first) down to `places` by playing
    /// qualifying ties among the weakest clubs. Returns the clubs that make
    /// the main draw, strongest first.
    func playCupQualifying(cupName: String, seeded: [Club], places: Int) -> [Club] {
        guard seeded.count > places, places > 0 else { return seeded }
        // Each tie knocks one club out, so we need this many ties, played by
        // the weakest 2 × ties clubs.
        let ties = seeded.count - places
        let direct = Array(seeded.prefix(seeded.count - ties * 2))
        var field = Array(seeded.suffix(ties * 2)).shuffled()
        var qualifiers: [Club] = []
        var lines: [String] = []
        while field.count >= 2 {
            let home = field.removeFirst(), away = field.removeFirst()
            let score = qualifyingScore(home, away)
            let homeWins: Bool
            var line = "\(home.name) \(score.home)-\(score.away) \(away.name)"
            if let pens = score.pens {
                homeWins = pens.0 > pens.1
                line += " (\(pens.0)-\(pens.1) on penalties)"
            } else {
                homeWins = score.home > score.away
            }
            let winner = homeWins ? home : away
            let loser = homeWins ? away : home
            qualifiers.append(winner)
            lines.append(line)
            if let user = userClubId, winner.id == user || loser.id == user {
                let won = winner.id == user
                addNews(
                    headline: won ? "Through to the \(cupName) First Round!" : "Out of the \(cupName) in qualifying",
                    body: won
                        ? "\(line). We've come through qualifying and are in the hat for the First Round proper, alongside the Football League clubs."
                        : "\(line). Our \(cupName) run is over before it began: we've gone out in the Fourth Qualifying Round.",
                    category: .result,
                    sender: "The Board"
                )
            }
        }
        if !lines.isEmpty {
            addNews(
                headline: "\(cupName) Fourth Qualifying Round results",
                body: "These clubs fought for the last places in the First Round:\n\n" + lines.joined(separator: "\n"),
                category: .result,
                sender: NewsItem.newsDesk
            )
        }
        // Strongest first again, as the draw expects.
        return (direct + qualifiers).sorted { lhs, rhs in
            if lhs.leagueTier.level != rhs.leagueTier.level { return lhs.leagueTier.level < rhs.leagueTier.level }
            return lhs.reputation > rhs.reputation
        }
    }
}
