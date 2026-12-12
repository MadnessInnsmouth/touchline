//
//  LeagueRules.swift
//  TouchlineServer
//
//  Fixtures, playing a round and what a manager may change. Matches are
//  played exactly as the game plays them: the computer's clubs pick their
//  side the way AI clubs do in a career, managers' clubs play the lineup and
//  tactics their manager sent.
//

import Foundation

enum LeagueError: Error, CustomStringConvertible {
    case invalid(String)
    case forbidden(String)
    case notFound(String)
    case conflict(String)

    var description: String {
        switch self {
        case .invalid(let m), .forbidden(let m), .notFound(let m), .conflict(let m): return m
        }
    }
}

extension OnlineLeague {

    // MARK: - Fixtures

    /// A round robin by the circle method: every club meets every other once
    /// per leg, home and away alternating, with a bye each round for an odd
    /// number of clubs.
    static func roundRobin(clubIds: [UUID], legs: Int) -> [OnlineFixture] {
        var ids: [UUID?] = clubIds.shuffled()
        if ids.count % 2 == 1 { ids.append(nil) }
        let n = ids.count
        guard n >= 2 else { return [] }
        var firstLeg: [[(UUID, UUID)]] = []
        for round in 0..<(n - 1) {
            var pairs: [(UUID, UUID)] = []
            for i in 0..<(n / 2) {
                guard let a = ids[i], let b = ids[n - 1 - i] else { continue }
                // Alternate who is at home so nobody plays every game away.
                pairs.append((round + i) % 2 == 0 ? (a, b) : (b, a))
            }
            firstLeg.append(pairs)
            // Keep the first club fixed and rotate the rest.
            let last = ids.removeLast()
            ids.insert(last, at: 1)
        }
        var fixtures: [OnlineFixture] = []
        for leg in 0..<max(1, min(2, legs)) {
            for (r, pairs) in firstLeg.enumerated() {
                let round = leg * firstLeg.count + r + 1
                for (home, away) in pairs {
                    let (h, a) = leg == 0 ? (home, away) : (away, home)
                    fixtures.append(OnlineFixture(id: UUID(), round: round, homeClubId: h, awayClubId: a, result: nil))
                }
            }
        }
        return fixtures
    }

    mutating func start(now: Date) throws {
        guard status == .lobby else { throw LeagueError.conflict("The league has already started.") }
        guard clubs.count >= 2 else { throw LeagueError.invalid("A league needs at least two clubs. Add computer clubs or invite more managers.") }
        fixtures = Self.roundRobin(clubIds: clubs.map(\.id), legs: legs)
        status = .running
        currentRound = 1
        roundOpenedAt = now
        for i in managers.indices { managers[i].ready = false }
    }

    // MARK: - Playing a round

    /// The date shown on the matches of a round: weekly from the first Saturday of the season.
    func matchDate(round: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let start = calendar.date(from: DateComponents(year: 2026, month: 8, day: 15))!
        let day = calendar.date(byAdding: .day, value: (round - 1) * 7, to: start) ?? start
        let f = DateFormatter()
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: day)
    }

    /// Plays every match of the current round, then a week passes: players
    /// recover and the next round opens.
    mutating func playCurrentRound(now: Date) {
        guard status == .running else { return }
        let round = currentRound
        for i in fixtures.indices where fixtures[i].round == round && fixtures[i].result == nil {
            playFixture(at: i, round: round)
        }
        // A week until the next round: fitness, sharpness and injuries.
        for c in clubs.indices {
            let physio = clubs[c].staff.filter { $0.role == .physio }.map(\.quality).max() ?? 0
            let rate = InjuryEngine.recoveryRate(medicalLevel: clubs[c].medicalFacilityLevel, physioQuality: physio)
            for p in clubs[c].players.indices {
                clubs[c].players[p].advanceDays(7, injuryRecoveryRate: rate)
            }
            // A managed side keeps its manager's lineup, minus anyone now unavailable.
            clubs[c].ensureTacticalIntegrity()
        }
        currentRound += 1
        for i in managers.indices { managers[i].ready = false }
        roundOpenedAt = now
        if currentRound > totalRounds { status = .finished }
    }

    private mutating func playFixture(at index: Int, round: Int) {
        let fixture = fixtures[index]
        guard let h = clubs.firstIndex(where: { $0.id == fixture.homeClubId }),
              let a = clubs.firstIndex(where: { $0.id == fixture.awayClubId }) else { return }
        var home = clubs[h]
        var away = clubs[a]
        // The computer's clubs choose their side as AI clubs do in a career.
        if isManaged(home.id) { home.ensureTacticalIntegrity() } else { home.prepareAIMatchday() }
        if isManaged(away.id) { away.ensureTacticalIntegrity() } else { away.prepareAIMatchday() }
        // ... and a way of playing that suits them against this opponent.
        if !isManaged(home.id) { MatchEngine.chooseAIStyle(for: home, against: away, isHome: true).apply(to: &home.tactics) }
        if !isManaged(away.id) { MatchEngine.chooseAIStyle(for: away, against: home, isHome: false).apply(to: &away.tactics) }
        let homeBans = home.players.filter { $0.suspendedMatches > 0 }.reduce(into: [UUID: Int]()) { $0[$1.id] = $1.suspendedMatches }
        let awayBans = away.players.filter { $0.suspendedMatches > 0 }.reduce(into: [UUID: Int]()) { $0[$1.id] = $1.suspendedMatches }

        let config = MatchEngine.SimulationConfig(matchWeek: round, competition: name, date: matchDate(round: round))
        let result = MatchEngine.simulateFullMatch(home: &home, away: &away, config: config)

        // A ban already running when the match kicked off has one match fewer to go.
        for p in home.players.indices {
            if let before = homeBans[home.players[p].id] {
                home.players[p].suspendedMatches = max(0, min(home.players[p].suspendedMatches, before - 1))
            }
        }
        for p in away.players.indices {
            if let before = awayBans[away.players[p].id] {
                away.players[p].suspendedMatches = max(0, min(away.players[p].suspendedMatches, before - 1))
            }
        }
        // Clubs only need recent results for form; the fixture keeps the full report.
        home.seasonResults = home.seasonResults.suffix(6).map { $0.compactedForArchive() }
        away.seasonResults = away.seasonResults.suffix(6).map { $0.compactedForArchive() }

        clubs[h] = home
        clubs[a] = away
        fixtures[index].result = result
    }

    // MARK: - A manager's team

    /// Applies the lineup and tactics a manager sent for their club.
    mutating func setTactics(_ request: TacticsRequest, forClub clubId: UUID) throws {
        guard let idx = clubs.firstIndex(where: { $0.id == clubId }) else { throw LeagueError.notFound("Club not found.") }
        var club = clubs[idx]
        let squad = Set(club.players.map(\.id))
        let available = Set(club.players.filter(\.isAvailable).map(\.id))
        var tactics = club.tactics

        if let raw = request.formation {
            guard let formation = FormationPreset(rawValue: raw) else { throw LeagueError.invalid("Unknown formation \(raw).") }
            tactics.formation = formation
        }
        if let raw = request.mentality {
            guard let v = Mentality(rawValue: raw) else { throw LeagueError.invalid("Unknown mentality \(raw).") }
            tactics.mentality = v
        }
        if let raw = request.pressing {
            guard let v = PressingIntensity(rawValue: raw) else { throw LeagueError.invalid("Unknown pressing \(raw).") }
            tactics.pressing = v
        }
        if let raw = request.tempo {
            guard let v = Tempo(rawValue: raw) else { throw LeagueError.invalid("Unknown tempo \(raw).") }
            tactics.tempo = v
        }
        if let raw = request.width {
            guard let v = Width(rawValue: raw) else { throw LeagueError.invalid("Unknown width \(raw).") }
            tactics.width = v
        }
        if let raw = request.passingStyle {
            guard let v = PassingStyle(rawValue: raw) else { throw LeagueError.invalid("Unknown passing style \(raw).") }
            tactics.passingStyle = v
        }
        if let xi = request.startingXI {
            guard xi.count == 11, Set(xi).count == 11 else { throw LeagueError.invalid("Pick eleven different players.") }
            guard xi.allSatisfy(squad.contains) else { throw LeagueError.invalid("Every starter must be in your squad.") }
            if let unavailable = xi.first(where: { !available.contains($0) }),
               let p = club.players.first(where: { $0.id == unavailable }) {
                throw LeagueError.invalid("\(p.fullName) is injured or suspended.")
            }
            tactics.startingXI = xi
        }
        if let subs = request.substitutes {
            guard subs.count <= 7, Set(subs).count == subs.count else { throw LeagueError.invalid("Name up to seven different substitutes.") }
            guard subs.allSatisfy(squad.contains) else { throw LeagueError.invalid("Every substitute must be in your squad.") }
            guard Set(subs).isDisjoint(with: tactics.startingXI) else { throw LeagueError.invalid("A starter cannot also be a substitute.") }
            tactics.substitutes = subs.filter(available.contains)
        }
        for (taker, keyPath) in [(request.captain, \Tactics.captain), (request.penaltyTaker, \Tactics.penaltyTaker),
                                 (request.freeKickTaker, \Tactics.freeKickTaker), (request.cornerTaker, \Tactics.cornerTaker)] {
            guard let id = taker else { continue }
            guard squad.contains(id) else { throw LeagueError.invalid("Set-piece takers and the captain must be in your squad.") }
            tactics[keyPath: keyPath] = id
        }
        club.tactics = tactics
        club.ensureTacticalIntegrity()
        clubs[idx] = club
    }
}

/// What a manager can send. Every field is optional: only what is sent changes.
struct TacticsRequest: Codable {
    var formation: String?
    var mentality: String?
    var pressing: String?
    var tempo: String?
    var width: String?
    var passingStyle: String?
    var startingXI: [UUID]?
    var substitutes: [UUID]?
    var captain: UUID?
    var penaltyTaker: UUID?
    var freeKickTaker: UUID?
    var cornerTaker: UUID?
}
