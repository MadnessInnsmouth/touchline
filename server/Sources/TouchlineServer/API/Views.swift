//
//  Views.swift
//  TouchlineServer
//
//  What the API sends back. Kept separate from the stored league so a
//  manager's token, or another manager's squad, can never leak into a
//  response by accident.
//

import Foundation

struct ManagerSummary: Codable {
    var name: String
    var clubId: UUID
    var clubName: String
    var isHost: Bool
    var ready: Bool
}

struct ClubSummary: Codable {
    var id: UUID
    var name: String
    var shortName: String
    var primaryColor: String
    var secondaryColor: String
    var league: String
    var managerName: String?
}

struct FixtureSummary: Codable {
    var id: UUID
    var round: Int
    var homeClubId: UUID
    var awayClubId: UUID
    var homeName: String
    var awayName: String
    var homeGoals: Int?
    var awayGoals: Int?
}

struct Me: Codable {
    var managerId: UUID
    var name: String
    var clubId: UUID
    var isHost: Bool
    var ready: Bool
}

struct LeagueView: Codable {
    var id: UUID
    var name: String
    /// Only for the league's own managers.
    var inviteCode: String?
    var status: LeagueStatus
    var legs: Int
    var roundDeadlineHours: Double
    var currentRound: Int
    var totalRounds: Int
    var roundDeadline: Date?
    var managers: [ManagerSummary]
    var clubs: [ClubSummary]
    var table: [StandingRow]
    var fixtures: [FixtureSummary]
    var me: Me?

    init(_ league: OnlineLeague, viewer: OnlineManager?) {
        id = league.id
        name = league.name
        inviteCode = viewer == nil ? nil : league.inviteCode
        status = league.status
        legs = league.legs
        roundDeadlineHours = league.roundDeadlineHours
        currentRound = league.currentRound
        totalRounds = league.totalRounds
        roundDeadline = league.roundDeadline
        managers = league.managers.map {
            ManagerSummary(name: $0.name, clubId: $0.clubId, clubName: league.club($0.clubId)?.name ?? "", isHost: $0.isHost, ready: $0.ready)
        }
        clubs = league.clubs.map {
            ClubSummary(id: $0.id, name: $0.name, shortName: $0.shortName, primaryColor: $0.primaryColor,
                        secondaryColor: $0.secondaryColor, league: $0.leagueTier.displayName,
                        managerName: league.manager(ofClub: $0.id)?.name)
        }
        table = league.table
        fixtures = league.fixtures.sorted { ($0.round, $0.id.uuidString) < ($1.round, $1.id.uuidString) }.map {
            FixtureSummary(id: $0.id, round: $0.round, homeClubId: $0.homeClubId, awayClubId: $0.awayClubId,
                           homeName: league.club($0.homeClubId)?.name ?? "?", awayName: league.club($0.awayClubId)?.name ?? "?",
                           homeGoals: $0.result?.homeGoals, awayGoals: $0.result?.awayGoals)
        }
        me = viewer.map { Me(managerId: $0.id, name: $0.name, clubId: $0.clubId, isHost: $0.isHost, ready: $0.ready) }
    }
}

struct PlayerView: Codable {
    var id: UUID
    var name: String
    var shortName: String
    var positions: [String]
    var overall: Int
    var age: Int
    var fitness: Int
    var sharpness: Int
    var form: Double?
    var available: Bool
    var status: String?
    var appearances: Int
    var goals: Int
    var assists: Int

    init(_ p: Player) {
        id = p.id
        name = p.fullName
        shortName = p.displayName
        positions = p.positions.map(\.rawValue)
        overall = p.overall
        age = p.age
        fitness = Int(p.matchFitness.rounded())
        sharpness = Int(p.sharpness.rounded())
        form = p.form.isEmpty ? nil : (p.averageForm * 10).rounded() / 10
        available = p.isAvailable
        if let injury = p.injury {
            status = "Injured: \(injury.type.displayName), \(injury.timeOutText)"
        } else if p.suspendedMatches > 0 {
            status = "Suspended for \(p.suspendedMatches) match\(p.suspendedMatches == 1 ? "" : "es")"
        } else {
            status = nil
        }
        appearances = p.seasonStats.appearances
        goals = p.seasonStats.goals
        assists = p.seasonStats.assists
    }
}

struct TacticsView: Codable {
    var formation: String
    var positions: [String]
    var mentality: String
    var pressing: String
    var tempo: String
    var width: String
    var passingStyle: String
    var startingXI: [UUID]
    var substitutes: [UUID]
    var captain: UUID?
    var penaltyTaker: UUID?
    var freeKickTaker: UUID?
    var cornerTaker: UUID?

    init(_ t: Tactics) {
        formation = t.formation.rawValue
        positions = t.formation.defaultPositions.map(\.rawValue)
        mentality = t.mentality.rawValue
        pressing = t.pressing.rawValue
        tempo = t.tempo.rawValue
        width = t.width.rawValue
        passingStyle = t.passingStyle.rawValue
        startingXI = t.startingXI
        substitutes = t.substitutes
        captain = t.captain
        penaltyTaker = t.penaltyTaker
        freeKickTaker = t.freeKickTaker
        cornerTaker = t.cornerTaker
    }
}

struct SquadView: Codable {
    var clubId: UUID
    var clubName: String
    var players: [PlayerView]
    var tactics: TacticsView
    var nextFixture: FixtureSummary?
}

struct EventView: Codable {
    var minute: Int
    var type: String
    var isHome: Bool
    var text: String
    var detail: String
}

struct RatingView: Codable {
    var playerId: UUID
    var name: String
    var isHome: Bool
    var rating: Double
}

struct StatsView: Codable {
    var possession: Double
    var shots: Int
    var shotsOnTarget: Int
    var corners: Int
    var fouls: Int
    var xG: Double
}

struct MatchView: Codable {
    var fixture: FixtureSummary
    var played: Bool
    var homeStats: StatsView?
    var awayStats: StatsView?
    var shootout: String?
    var manOfTheMatch: String?
    var events: [EventView]
    var ratings: [RatingView]

    init(_ fixture: OnlineFixture, in league: OnlineLeague) {
        self.fixture = FixtureSummary(
            id: fixture.id, round: fixture.round, homeClubId: fixture.homeClubId, awayClubId: fixture.awayClubId,
            homeName: league.club(fixture.homeClubId)?.name ?? "?", awayName: league.club(fixture.awayClubId)?.name ?? "?",
            homeGoals: fixture.result?.homeGoals, awayGoals: fixture.result?.awayGoals)
        guard let r = fixture.result else {
            played = false; events = []; ratings = []
            return
        }
        played = true
        func stats(_ s: MatchStats) -> StatsView {
            StatsView(possession: s.possession, shots: s.shots, shotsOnTarget: s.shotsOnTarget,
                      corners: s.corners, fouls: s.fouls, xG: (s.xG * 100).rounded() / 100)
        }
        homeStats = stats(r.homeStats)
        awayStats = stats(r.awayStats)
        shootout = r.shootout?.scoreText
        let home = league.club(fixture.homeClubId)
        let away = league.club(fixture.awayClubId)
        func player(_ id: UUID) -> (Player, Bool)? {
            if let p = home?.players.first(where: { $0.id == id }) { return (p, true) }
            if let p = away?.players.first(where: { $0.id == id }) { return (p, false) }
            return nil
        }
        manOfTheMatch = r.manOfTheMatch.flatMap { player($0)?.0.fullName }
        events = r.events.map { EventView(minute: $0.minute, type: $0.type.rawValue, isHome: $0.isHomeTeam,
                                          text: $0.shortText, detail: $0.detailText) }
        ratings = r.playerRatings.compactMap { id, rating in
            player(id).map { RatingView(playerId: id, name: $0.0.displayName, isHome: $0.1, rating: rating) }
        }.sorted { $0.rating > $1.rating }
    }
}

struct OptionsView: Codable {
    var formations: [String]
    /// The positions of each formation, in lineup order.
    var formationPositions: [String: [String]]
    var mentalities: [String]
    var pressing: [String]
    var tempos: [String]
    var widths: [String]
    var passingStyles: [String]
    /// Named styles: each sets the five instructions at once.
    var playStyles: [PlayStyleOption]

    struct PlayStyleOption: Codable {
        var id: String
        var name: String
        var summary: String
        var needs: String
        var mentality: String
        var pressing: String
        var tempo: String
        var width: String
        var passingStyle: String
    }

    static let current = OptionsView(
        formations: FormationPreset.allCases.map(\.rawValue),
        formationPositions: Dictionary(uniqueKeysWithValues: FormationPreset.allCases.map {
            ($0.rawValue, $0.defaultPositions.map(\.rawValue))
        }),
        mentalities: Mentality.allCases.map(\.rawValue),
        pressing: PressingIntensity.allCases.map(\.rawValue),
        tempos: Tempo.allCases.map(\.rawValue),
        widths: Width.allCases.map(\.rawValue),
        passingStyles: PassingStyle.allCases.map(\.rawValue),
        playStyles: PlayStyle.allCases.map {
            PlayStyleOption(id: $0.rawValue, name: $0.displayName, summary: $0.summary, needs: $0.needs,
                            mentality: $0.mentality.rawValue, pressing: $0.pressing.rawValue, tempo: $0.tempo.rawValue,
                            width: $0.width.rawValue, passingStyle: $0.passingStyle.rawValue)
        }
    )
}
