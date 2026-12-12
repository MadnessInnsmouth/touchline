//
//  TieSummary.swift
//  Touchline
//
//  Two-legged knockout ties (European knockouts, play-off and EFL Cup
//  semi-finals): the other leg's score and the aggregate, for showing next
//  to either leg.
//

import Foundation

extension GameState {

    /// 1 or 2 when the fixture is a leg of a two-legged tie.
    func legNumber(of fixture: Fixture) -> Int? {
        if let eid = fixture.europeanFixtureId {
            for comp in europeanCompetitions {
                if let e = comp.fixtures.first(where: { $0.id == eid }), e.leg == 1 || e.leg == 2 { return e.leg }
            }
            return nil
        }
        if fixture.cupRound == Self.playOffFirstLeg { return 1 }
        if fixture.cupRound == Self.playOffSecondLeg { return 2 }
        return nil
    }

    /// The other leg of the same tie, once it is on the fixture list.
    func otherLeg(of fixture: Fixture) -> Fixture? {
        if let eid = fixture.europeanFixtureId {
            for comp in europeanCompetitions {
                guard let e = comp.fixtures.first(where: { $0.id == eid }), e.leg == 1 || e.leg == 2 else { continue }
                guard let partner = comp.fixtures.first(where: {
                    $0.stage == e.stage && $0.leg == 3 - e.leg
                        && $0.homeClubId == e.awayClubId && $0.awayClubId == e.homeClubId
                }) else { return nil }
                return season.fixtures.first { $0.europeanFixtureId == partner.id }
            }
            return nil
        }
        guard let leg = legNumber(of: fixture) else { return nil }
        let otherRound = leg == 1 ? Self.playOffSecondLeg : Self.playOffFirstLeg
        return season.fixtures.first {
            $0.competition == fixture.competition && $0.cupRound == otherRound
                && $0.homeClubId == fixture.awayClubId && $0.awayClubId == fixture.homeClubId
        }
    }

    /// Lines to show with a leg: the other leg's score (or date), and once
    /// both are played the aggregate and who went through.
    func tieLines(for fixture: Fixture) -> [String] {
        guard let leg = legNumber(of: fixture) else { return [] }
        let other = otherLeg(of: fixture)
        let first = leg == 1 ? fixture : other
        let second = leg == 2 ? fixture : other
        func score(_ f: Fixture) -> String {
            guard let r = f.result, f.isPlayed else {
                return "\(clubName(for: f.homeClubId)) v \(clubName(for: f.awayClubId)), \(f.date)"
            }
            return "\(clubName(for: f.homeClubId)) \(r.playedHomeGoals)-\(r.playedAwayGoals) \(clubName(for: f.awayClubId))"
        }
        var lines: [String] = []
        if leg == 2, let first { lines.append("First leg: \(score(first))") }
        if leg == 1, let second { lines.append("Second leg: \(score(second))") }
        // The aggregate, from the second leg's home side's point of view.
        if let first, let second, let r1 = first.result, first.isPlayed {
            let home = second.homeClubId, away = second.awayClubId
            let firstHome = r1.playedAwayGoals   // second-leg home side were away in the first leg
            let firstAway = r1.playedHomeGoals
            if let r2 = second.result, second.isPlayed {
                let aggHome = firstHome + r2.playedHomeGoals
                let aggAway = firstAway + r2.playedAwayGoals
                var line = "Aggregate: \(clubName(for: home)) \(aggHome)-\(aggAway) \(clubName(for: away))"
                if let hp = r2.homePenalties, let ap = r2.awayPenalties {
                    let winner = hp > ap ? home : away
                    line += ". \(clubName(for: winner)) win \(max(hp, ap))-\(min(hp, ap)) on penalties"
                } else if aggHome != aggAway {
                    line += ". \(clubName(for: aggHome > aggAway ? home : away)) go through"
                }
                lines.append(line)
            } else {
                lines.append("Aggregate so far: \(clubName(for: home)) \(firstHome)-\(firstAway) \(clubName(for: away))")
            }
        }
        return lines
    }
}
