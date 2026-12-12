//
//  SeasonCalendar.swift
//  Touchline
//
//  The shape of a season. Every competition shares one numbered list of
//  "slots" (the matchWeek on a fixture): a Saturday for each week, and a
//  Wednesday cup night after most of them.
//
//    Saturday 1           super cups (champions v cup winners)
//    Saturdays 2 onward   league rounds
//    Wednesdays           national cups, league cups and trophies, plus the
//                         extra league rounds of 24-club divisions
//
//  Leagues play their real number of rounds (38 in the Scottish Premiership,
//  34 in MLS, 36 in the HNL) and every season still finishes in May.
//

import Foundation

public enum SeasonCalendar {
    /// Wednesdays follow these Saturdays (0 = the opening Saturday).
    private static let midweekAfterSaturday = Array(1...38)
    private static let saturdays = 60

    private struct Slot { let dayOffset: Int; let midweek: Bool; let index: Int }

    /// slot number (1-based) -> day offset from the opening Saturday.
    private static let table: [Slot] = {
        var slots: [Slot] = []
        var midweekIndex = 0
        for week in 0..<saturdays {
            slots.append(Slot(dayOffset: week * 7, midweek: false, index: week + 1))
            if midweekAfterSaturday.contains(week) {
                midweekIndex += 1
                slots.append(Slot(dayOffset: week * 7 + 4, midweek: true, index: midweekIndex))
            }
        }
        return slots
    }()

    /// Days after the opening Saturday that a slot is played.
    public static func dayOffset(forSlot slot: Int) -> Int {
        let base = baseDayOffset(forSlot: slot)
        return base + breakDays(after: base)
    }

    private static func baseDayOffset(forSlot slot: Int) -> Int {
        guard slot >= 1 else { return 0 }
        if slot <= table.count { return table[slot - 1].dayOffset }
        return table.last!.dayOffset + (slot - table.count) * 7
    }

    // MARK: - International breaks

    /// Whether the season being played stops for international windows. Set
    /// from the save (seasons begun before breaks existed keep their dates)
    /// and switched on whenever a new season's fixtures are drawn.
    public static var internationalBreaks = false

    /// The Saturdays (1-based) after which the clubs stop for an
    /// international window: September, October, November and March.
    public static let breakAfterSaturdays = [5, 9, 13, 30]

    /// Extra days added to a slot that falls after one or more breaks.
    private static func breakDays(after base: Int) -> Int {
        guard internationalBreaks else { return 0 }
        return breakAfterSaturdays.filter { base > ($0 - 1) * 7 }.count * 7
    }

    /// Days after the opening Saturday of each international window's two
    /// match days (a Thursday and the Sunday after), in season order.
    /// Without breaks the matches still fall on those days, between the
    /// weekend and midweek rounds.
    public static func internationalWindowOffsets() -> [(month: Int, offsets: [Int])] {
        let months = [9, 10, 11, 3]
        return breakAfterSaturdays.enumerated().map { index, saturday in
            let saturdayOffset = dayOffset(forSlot: Self.saturday(saturday))
            return (months[index], [saturdayOffset + 5, saturdayOffset + 8])
        }
    }

    public static func isMidweek(_ slot: Int) -> Bool {
        slot >= 1 && slot <= table.count && table[slot - 1].midweek
    }

    /// The slot of the nth Saturday (1-based).
    public static func saturday(_ n: Int) -> Int {
        table.firstIndex { !$0.midweek && $0.index == n }.map { $0 + 1 } ?? n
    }

    /// The slot of the nth Wednesday (1-based).
    public static func wednesday(_ n: Int) -> Int {
        table.firstIndex { $0.midweek && $0.index == n }.map { $0 + 1 } ?? saturday(n)
    }

    // MARK: - Who plays when

    /// Wednesdays for each kind of cup, earliest round first. Cups with fewer
    /// rounds use the last ones, so every final lands on the same night.
    public static func cupNights(for kind: CupKind) -> [Int] {
        switch kind {
        case .national: return [6, 11, 16, 21, 26, 31, 35].map(wednesday)
        case .league: return [2, 4, 8, 13, 18, 23, 28].map(wednesday)
        case .trophy: return [3, 9, 14, 19, 24, 29].map(wednesday)
        case .superCup: return [saturday(1)]
        }
    }

    /// Wednesdays free of cups, used for midweek league rounds.
    /// The FA Cup's Fourth Qualifying Round: a league-cup Wednesday, which
    /// the non-league clubs playing it never have a match on.
    public static var cupQualifyingNight: Int { wednesday(4) }

    /// Kept free for the second legs of two-legged cup semi-finals (the EFL
    /// Cup's semis are on Wednesday 23, its final on Wednesday 28).
    public static var cupSecondLegNight: Int { wednesday(25) }

    private static let leagueMidweeks: [Int] = {
        let cupWeds: Set<Int> = Set([6, 11, 16, 21, 26, 31, 35, 2, 4, 8, 13, 18, 23, 28, 3, 9, 14, 19, 24, 29, 25])
        return (1...midweekAfterSaturday.count).filter { !cupWeds.contains($0) }.map(wednesday)
    }()

    /// Slots for a league's rounds: Saturdays 2 to 39, then free Wednesdays.
    public static func leagueSlots(rounds: Int) -> [Int] {
        let weekend = (2...39).map(saturday)
        if rounds <= weekend.count { return Array(weekend.prefix(rounds)) }
        let extra = Array(leagueMidweeks.prefix(rounds - weekend.count))
        var slots = (weekend + extra).sorted()
        // More rounds than Saturdays and free Wednesdays: carry on into June.
        var next = 40
        while slots.count < rounds { slots.append(saturday(next)); next += 1 }
        return slots
    }
}

// MARK: - Real season lengths

extension LeagueTier {
    /// Matches each club plays in a season, as in the real competition.
    /// Leagues not listed play every opponent home and away.
    public func seasonRounds(clubCount: Int) -> Int {
        let doubleRoundRobin = 2 * (clubCount - 1)
        switch rawValue {
        case 91: return 38                 // Scottish Premiership: 33 rounds plus the split
        case 92: return 36                 // Scottish Championship: four rounds of ten
        case 111: return 32                // Liga Profesional: Apertura and Clausura group stages
        case 121: return 26                // A-League Men
        case 131: return 32                // Austrian Bundesliga: 22 plus the split
        case 151: return 36                // SuperSport HNL: four rounds of ten
        case 161: return 35                // Chance Liga: 30 plus the split
        case 171: return 32                // Danish Superliga: 22 plus the split
        case 181: return 32                // Greek Super League: 26 plus the play-offs
        case 201: return 38                // K League 1: 33 plus the split
        case 241: return 40                // Romanian SuperLiga: 30 plus the play-offs
        case 271: return 37                // Serbian SuperLiga: 30 plus the split
        case 291: return 38                // Swiss Super League: 33 plus the split
        case 292: return 40                // Swiss Challenge League: nine clubs, one rests each round
        case 311: return 34                // Major League Soccer
        case 312: return 31                // USL Championship: 25 clubs, one rests each round
        case 101: return 40                // Belgian Pro League: 30 plus the play-offs
        default: return doubleRoundRobin
        }
    }
}
