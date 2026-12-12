//
//  OnlineLeague.swift
//  TouchlineServer
//
//  A league shared by several managers. The server owns it: every match is
//  played here with the game's own engine, so nobody can edit a result or a
//  squad on their phone. Managers only send their lineup and tactics.
//

import Foundation

struct OnlineManager: Codable {
    var id: UUID
    var name: String
    /// Secret sent as a bearer token. Never returned by any endpoint except
    /// to the manager who joined, once.
    var token: String
    var clubId: UUID
    var isHost: Bool
    /// Ready for the next round to be played.
    var ready: Bool
}

struct OnlineFixture: Codable {
    var id: UUID
    var round: Int
    var homeClubId: UUID
    var awayClubId: UUID
    var result: MatchResult?
}

enum LeagueStatus: String, Codable {
    /// Waiting for managers to join; the host starts it.
    case lobby
    case running
    case finished
}

struct OnlineLeague: Codable {
    var id: UUID
    var name: String
    var inviteCode: String
    var createdAt: Date
    var status: LeagueStatus
    /// 1: everyone plays everyone once. 2: home and away.
    var legs: Int
    /// A round is played when every manager is ready, or this many hours
    /// after it opened (0: only when everyone is ready).
    var roundDeadlineHours: Double
    /// The next round to be played, from 1.
    var currentRound: Int
    var roundOpenedAt: Date?
    var managers: [OnlineManager]
    /// Every club in the league, managed or run by the computer.
    var clubs: [Club]
    var fixtures: [OnlineFixture]

    static let maxClubs = 24
    static let maxManagers = 20

    var totalRounds: Int { fixtures.map(\.round).max() ?? 0 }

    func club(_ id: UUID) -> Club? { clubs.first { $0.id == id } }
    func manager(token: String) -> OnlineManager? {
        managers.first { constantTimeEquals($0.token, token) }
    }
    func manager(ofClub id: UUID) -> OnlineManager? { managers.first { $0.clubId == id } }
    func isManaged(_ clubId: UUID) -> Bool { managers.contains { $0.clubId == clubId } }

    /// The round is due: everyone is ready, or its deadline has passed.
    func roundIsDue(now: Date) -> Bool {
        guard status == .running, currentRound <= totalRounds else { return false }
        if !managers.isEmpty && managers.allSatisfy(\.ready) { return true }
        guard roundDeadlineHours > 0, let opened = roundOpenedAt else { return false }
        return now.timeIntervalSince(opened) >= roundDeadlineHours * 3600
    }

    var roundDeadline: Date? {
        guard status == .running, roundDeadlineHours > 0, let opened = roundOpenedAt else { return nil }
        return opened.addingTimeInterval(roundDeadlineHours * 3600)
    }
}

// MARK: - Table

struct StandingRow: Codable {
    var clubId: UUID
    var clubName: String
    var managerName: String?
    var played = 0, won = 0, drawn = 0, lost = 0, goalsFor = 0, goalsAgainst = 0
    var points: Int { won * 3 + drawn }
    var goalDifference: Int { goalsFor - goalsAgainst }

    enum CodingKeys: String, CodingKey {
        case clubId, clubName, managerName, played, won, drawn, lost, goalsFor, goalsAgainst, points, goalDifference
    }

    init(clubId: UUID, clubName: String, managerName: String?) {
        self.clubId = clubId
        self.clubName = clubName
        self.managerName = managerName
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        clubId = try c.decode(UUID.self, forKey: .clubId)
        clubName = try c.decode(String.self, forKey: .clubName)
        managerName = try c.decodeIfPresent(String.self, forKey: .managerName)
        played = try c.decode(Int.self, forKey: .played)
        won = try c.decode(Int.self, forKey: .won)
        drawn = try c.decode(Int.self, forKey: .drawn)
        lost = try c.decode(Int.self, forKey: .lost)
        goalsFor = try c.decode(Int.self, forKey: .goalsFor)
        goalsAgainst = try c.decode(Int.self, forKey: .goalsAgainst)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(clubId, forKey: .clubId)
        try c.encode(clubName, forKey: .clubName)
        try c.encodeIfPresent(managerName, forKey: .managerName)
        try c.encode(played, forKey: .played)
        try c.encode(won, forKey: .won)
        try c.encode(drawn, forKey: .drawn)
        try c.encode(lost, forKey: .lost)
        try c.encode(goalsFor, forKey: .goalsFor)
        try c.encode(goalsAgainst, forKey: .goalsAgainst)
        try c.encode(points, forKey: .points)
        try c.encode(goalDifference, forKey: .goalDifference)
    }
}

extension OnlineLeague {
    var table: [StandingRow] {
        var rows: [UUID: StandingRow] = [:]
        for club in clubs {
            rows[club.id] = StandingRow(clubId: club.id, clubName: club.name, managerName: manager(ofClub: club.id)?.name)
        }
        for fixture in fixtures {
            guard let r = fixture.result else { continue }
            rows[fixture.homeClubId]?.record(scored: r.homeGoals, conceded: r.awayGoals)
            rows[fixture.awayClubId]?.record(scored: r.awayGoals, conceded: r.homeGoals)
        }
        return rows.values.sorted {
            if $0.points != $1.points { return $0.points > $1.points }
            if $0.goalDifference != $1.goalDifference { return $0.goalDifference > $1.goalDifference }
            if $0.goalsFor != $1.goalsFor { return $0.goalsFor > $1.goalsFor }
            return $0.clubName < $1.clubName
        }
    }
}

extension StandingRow {
    mutating func record(scored: Int, conceded: Int) {
        played += 1
        goalsFor += scored
        goalsAgainst += conceded
        if scored > conceded { won += 1 } else if scored == conceded { drawn += 1 } else { lost += 1 }
    }
}

/// Compares secrets without leaking how much of a guess was right through timing.
func constantTimeEquals(_ a: String, _ b: String) -> Bool {
    let x = Array(a.utf8), y = Array(b.utf8)
    guard x.count == y.count else { return false }
    var diff: UInt8 = 0
    for i in x.indices { diff |= x[i] ^ y[i] }
    return diff == 0
}
