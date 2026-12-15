//
//  MatchEngine.swift
//  Touchline
//
//  Minute-by-minute match simulation.
//
//  Each minute one side has the ball. Who has it depends on the strength of
//  the two midfields (and how each side wants to play); what that side does
//  with it depends on its attack against the other side's defence. Players
//  are rated for the position they are actually playing, so a centre-back
//  up front or a winger at left-back is a real weakness. Tactics trade one
//  thing for another: going for it creates chances and leaves gaps, a low
//  block concedes shots but few good ones, a high press wins the ball high
//  and tires legs.
//
//  The match can stop at any minute (for the manager's changes, or when one
//  of the manager's players is hurt) and pick up exactly where it left off.
//  The manager's side is never changed by the engine unless the manager has
//  asked the assistant to make substitutions; an injured player who cannot
//  carry on is the one exception, and even then a live match stops first so
//  the manager can choose who comes on.
//

import Foundation

public struct MatchEngine {

    // MARK: - Match Configuration

    public struct SimulationConfig {
        public var neutralVenue: Bool
        public var matchWeek: Int
        public var competition: String
        public var date: String
        public var isKnockout: Bool
        /// 0 for an ordinary match; 1-3 for a derby of rising ferocity.
        public var derbyIntensity: Int
        /// Coaching influence on each side (1.0 = neutral; a few percent either way).
        public var homeCoachingMultiplier: Double
        public var awayCoachingMultiplier: Double
        /// The club whose manager is the user in this match. The engine never
        /// makes changes to this side on its own (see `userAutoSubs`).
        public var userClubId: UUID?
        /// Live match: stop when one of the user's players cannot carry on, so
        /// the manager picks the replacement.
        public var pauseForUserDecisions: Bool
        /// When (if ever) the assistant manager may make substitutions for
        /// the user's side.
        public var userAutoSubs: MatchSettings.AutoSubTiming
        public var userAutoSubAggression: MatchSettings.AutoSubAggression
        /// The weather on the day.
        public var weather: MatchWeather = .clear
        /// Write commentary (off for matches between two other clubs).
        public var narrate: Bool = true
        /// A women's match: the commentary says "she" and "her".
        public var isWomen: Bool = false
        /// The second leg of a two-legged knockout tie: extra time and
        /// penalties follow if the sides are level on aggregate. The carries
        /// are the goals each side (as home and away tonight) scored in the
        /// first leg.
        public var isSecondLeg: Bool = false
        public var homeAggregateCarry: Int = 0
        public var awayAggregateCarry: Int = 0

        public init(
            neutralVenue: Bool = false,
            matchWeek: Int = 1,
            competition: String = "League Match",
            date: String = "2024-09-01",
            isKnockout: Bool = false,
            derbyIntensity: Int = 0,
            homeCoachingMultiplier: Double = 1.0,
            awayCoachingMultiplier: Double = 1.0,
            userClubId: UUID? = nil,
            pauseForUserDecisions: Bool = false,
            userAutoSubs: MatchSettings.AutoSubTiming = .off,
            userAutoSubAggression: MatchSettings.AutoSubAggression = .balanced
        ) {
            self.neutralVenue = neutralVenue
            self.matchWeek = matchWeek
            self.competition = competition
            self.date = date
            self.isKnockout = isKnockout
            self.derbyIntensity = max(0, min(3, derbyIntensity))
            self.homeCoachingMultiplier = max(0.9, min(1.1, homeCoachingMultiplier))
            self.awayCoachingMultiplier = max(0.9, min(1.1, awayCoachingMultiplier))
            self.userClubId = userClubId
            self.pauseForUserDecisions = pauseForUserDecisions
            self.userAutoSubs = userAutoSubs
            self.userAutoSubAggression = userAutoSubAggression
        }
    }

    // MARK: - Tuning

    /// Calibrated by simulating tens of thousands of matches: two equal sides
    /// produce about 2.6 goals, 11-12 shots, 4-5 on target, 4-5 corners and 11
    /// fouls each, with home/draw/away close to 45/25/30. A side five rating
    /// points better wins about 60% at home; a gulf of twenty still loses or
    /// draws about one match in ten.
    enum Tuning {
        static let shotBase = 0.200
        static let shotExponent = 2.4
        static let possessionExponent = 3.6
        /// Soft caps (in log space) so huge mismatches stay football, not cricket.
        static let threatCap = 0.23
        static let possessionCap = 1.1
        static let cornerPerMinute = 0.062
        static let foulPerMinute = 0.235
        static let cardPerFoul = 0.165
        static let straightRedPerFoul = 0.0018
        static let penaltyPerFoul = 0.0125
        /// About one and a half shots at goal from free kicks a game, as in the
        /// top leagues (0.19 gave four, and a fifth of all goals).
        static let directFreeKickPerFoul = 0.07
        static let offsidePerMinute = 0.042
        static let counterBase = 0.010
        static let homeAdvantage = 1.035
        /// Offsets that make an average side's tactical fits come out near
        /// zero (measured across the top two divisions of every country; the
        /// press offset allows for legs tiring through an average match).
        static let pressTechniqueOffset = 3.8
        static let aerialOffset = -3.4
        static let paceOffset = 3.2
        static let crossingOffset = -3.7
        static let organisationOffset = -6.4
        static let lowBlockOffset = -2.85
        /// The outlook's threat difference, measured over 6,000 simulated
        /// matches, converts to goal difference per game at about 1 : 11.
        static let outlookToGoals = 0.09
        /// What each style costs in a real match beyond what the outlook's
        /// three snapshots see: the extra fouls (and so set pieces and
        /// cards) of a high press, possession given away by long balls, and
        /// the way the instructions of a style compound one another over
        /// ninety minutes. Measured as actual minus projected goal
        /// difference over 8,000 matched pairs in the top two English
        /// divisions; without it the outlook oversold the long-ball and
        /// pressing styles by up to a tenth of a goal a game.
        static func styleCorrection(_ style: PlayStyle) -> Double {
            switch style {
            case .balanced: return 0
            case .tikiTaka: return -0.016
            case .gegenpress: return -0.055
            case .counterAttack: return -0.028
            case .wingPlay: return 0.016
            case .routeOne: return -0.092
            case .parkTheBus: return -0.062
            }
        }
        /// Quick simulation (`simulateQuickMatch`), measured against the full
        /// engine: open-play goals per unit of projected threat, goals from
        /// set pieces and penalties, bookings, red cards and ratings.
        static let quickOpenPlayScale = 0.087
        static let quickSetPieceGoals = 0.30
        static let quickYellowsPerSide = 2.0
        static let quickRedCardChance = 0.022
        static let quickBaseRating = 6.0
        static let quickRatingSpread = 0.35
        static let xgMedian = 0.066
        static let xgSpread = 0.95
        static let blockRate = 0.23
        /// Chance per player per minute of something going wrong physically.
        /// About two time-loss match injuries in five games per club, nearer
        /// the elite game's rate (0.00009 left barely 2% of players injured
        /// at any time, against the eight to ten per cent of real squads).
        static let injuryHazard = 0.00022
        static let maxSubs = 5
        static let maxWindows = 3
    }

    // MARK: - In-Match Player State

    struct ActiveMatchPlayer {
        var player: Player
        /// The position he is playing in this match.
        var slot: Position
        /// His ability in that position, before condition.
        var slotRating: Double
        var currentFatigue: Double = 0.0   // 0-100 during the game
        var currentRating: Double = 6.0
        var goals = 0
        var assists = 0
        var yellowCards = 0
        var isSentOff = false
        /// Matches banned for a red card (1 for a second yellow).
        var redCardBan = 0
        var isSubstitutedOut = false
        /// Went off hurt with no substitutions left: his side plays a man down.
        var leftInjured = false
        var minutesPlayed = 0
        /// Playing on through a knock: a little slower and more at risk.
        var carryingKnock = false
        /// Hurt and cannot carry on.
        var mustComeOff = false
        /// The manager has been told (live matches).
        var managerTold = false
        /// `InjuryEngine.baseMatchRisk`, worked out the first time it is
        /// needed: proneness hashes the player's id string, and was being
        /// recomputed for all 22 players in every minute of every match.
        var injuryProneness: Double?

        /// Form, morale, match fitness and sharpness: fixed for the match,
        /// so worked out once rather than every minute.
        let condition: Double

        init(player: Player, slot: Position) {
            self.player = player
            self.slot = slot
            self.slotRating = MatchEngine.rating(of: player, in: slot)
            let formModifier = 1.0 + ((player.averageForm - 6.5) * 0.012)
            var c = min(1.04, max(0.96, formModifier))
            c *= player.morale.performanceMultiplier
            c *= 0.82 + min(100.0, max(0.0, player.matchFitness)) / 100.0 * 0.18
            c *= 0.92 + min(100.0, max(0.0, player.sharpness)) / 100.0 * 0.08
            self.condition = c
            presence = player.physicalPresence
            reach = player.keeperReach
            buildPace = player.paceFromBuild
            let personality = player.personality
            bigMatchFactor = personality.bigMatchFactor
            fatigueFactor = personality.fatigueFactor
        }

        /// Build and temperament, fixed for the match (read every minute).
        let presence: Double
        let reach: Double
        let buildPace: Double
        let bigMatchFactor: Double
        let fatigueFactor: Double

        var isOnPitch: Bool { !isSentOff && !leftInjured && !isSubstitutedOut }

        /// Ability right now: position, form, morale, fitness, sharpness,
        /// tiredness and any knock he is carrying.
        func effectiveSkill() -> Double {
            guard isOnPitch else { return 0 }
            var skill = slotRating * condition
            skill *= 1.0 - (currentFatigue / 100.0) * 0.30
            if carryingKnock { skill *= 0.90 }
            if mustComeOff { skill *= 0.55 }
            return skill
        }
    }

    /// A player's level in a given position: his overall, adjusted by how his
    /// attributes suit the role, and by how used to it he is.
    static func rating(of player: Player, in slot: Position) -> Double {
        let primary = player.primaryPosition
        if slot == primary { return Double(player.overall) }
        let attrs = player.attributes
        let shift = Double(attrs.calculateOverall(for: slot) - attrs.calculateOverall(for: primary))
        var value = Double(player.overall) + shift
        let familiarity: Double
        if player.positions.contains(slot) {
            familiarity = 0.985
        } else if slot == .GK || primary == .GK {
            familiarity = 0.75
        } else if adjacent(primary, slot) {
            familiarity = 0.95
        } else if primary.category == slot.category {
            familiarity = 0.92
        } else {
            familiarity = 0.86
        }
        value *= familiarity
        return max(15, min(Double(player.overall), value))
    }

    private static let adjacentPairs: [(Position, Position)] = [
        (.LB, .LWB), (.RB, .RWB), (.LB, .CB), (.RB, .CB), (.CB, .CDM), (.CDM, .CM), (.CM, .CAM),
        (.LM, .LW), (.RM, .RW), (.LM, .LWB), (.RM, .RWB), (.CAM, .CF), (.CF, .ST), (.LW, .ST), (.RW, .ST),
        (.LM, .CM), (.RM, .CM), (.LW, .RW), (.LM, .RM), (.LB, .RB), (.LWB, .RWB), (.CAM, .LW), (.CAM, .RW)
    ]

    /// Adjacency as a flat lookup table, built once. This runs for every
    /// player in every slot of every club's auto-picked XI, every week: it
    /// used to build 24 sets per call and was the single biggest cost of
    /// simulating a matchweek.
    private static let adjacencyTable: [Bool] = {
        var table = [Bool](repeating: false, count: 15 * 15)
        for (a, b) in adjacentPairs {
            let i = positionIndex(a), j = positionIndex(b)
            table[i * 15 + j] = true
            table[j * 15 + i] = true
        }
        return table
    }()

    /// A position's place in `Position.allCases`, by switch: a dictionary
    /// keyed by position hashed its name string on every lookup.
    private static func positionIndex(_ p: Position) -> Int {
        switch p {
        case .GK: return 0
        case .CB: return 1
        case .LB: return 2
        case .RB: return 3
        case .LWB: return 4
        case .RWB: return 5
        case .CDM: return 6
        case .CM: return 7
        case .CAM: return 8
        case .LM: return 9
        case .RM: return 10
        case .LW: return 11
        case .RW: return 12
        case .ST: return 13
        case .CF: return 14
        }
    }

    private static func adjacent(_ a: Position, _ b: Position) -> Bool {
        adjacencyTable[positionIndex(a) * 15 + positionIndex(b)]
    }

    // MARK: - Side State

    struct SideState {
        var active: [ActiveMatchPlayer]
        var departed: [ActiveMatchPlayer] = []
        var bench: [Player]
        var subsUsed = 0
        var subWindowsUsed = 0
        var lastSubMinute = -1
        var goals = 0
        var shots = 0
        var shotsOnTarget = 0
        var corners = 0
        var fouls = 0
        var offsides = 0
        var saves = 0
        var tackles = 0
        var xG = 0.0
        var possessionMinutes = 0.0
        var defendingMinutes = 0.0

        init(club: Club) {
            let positions = club.tactics.formation.defaultPositions
            active = club.startingXIPlayers.enumerated().map { idx, player in
                ActiveMatchPlayer(player: player, slot: idx < positions.count ? positions[idx] : player.primaryPosition)
            }
            bench = club.substitutePlayers
        }

        /// Counted in place: filtering copied every player (and retained
        /// every string in him) twice a minute, a quarter of a match's cost.
        var onPitchCount: Int {
            var n = 0
            for i in active.indices where active[i].isOnPitch { n += 1 }
            return n
        }

        /// Substitutions are limited in number and in "windows": changes made
        /// at the same stoppage, or at half-time, count as one.
        func canSubstitute(atMinute minute: Int, extraTime: Bool) -> Bool {
            let maxSubs = Tuning.maxSubs + (extraTime ? 1 : 0)
            let maxWindows = Tuning.maxWindows + (extraTime ? 1 : 0)
            guard subsUsed < maxSubs else { return false }
            if minute == lastSubMinute || minute == 46 { return true }
            return subWindowsUsed < maxWindows
        }

        func subsRemaining(atMinute minute: Int, extraTime: Bool) -> Int {
            guard canSubstitute(atMinute: minute, extraTime: extraTime) else { return 0 }
            return max(0, Tuning.maxSubs + (extraTime ? 1 : 0) - subsUsed)
        }

        mutating func registerSubstitution(atMinute minute: Int) {
            if minute != lastSubMinute && minute != 46 { subWindowsUsed += 1 }
            lastSubMinute = minute
            subsUsed += 1
        }

        var allPlayers: [ActiveMatchPlayer] { active + departed }
    }

    // MARK: - Public API

    /// Standard convenience signature.
    public static func simulateMatch(home: Club, away: Club, neutralVenue: Bool = false) -> MatchResult {
        var mutableHome = home
        var mutableAway = away
        let config = SimulationConfig(neutralVenue: neutralVenue)
        return simulateCore(homeClub: &mutableHome, awayClub: &mutableAway, config: config, resume: nil, pauseAfter: nil).0
    }

    /// Full match simulation returning updated club rosters (with fatigue, cards, injuries applied) and MatchResult.
    public static func simulateFullMatch(home: inout Club, away: inout Club, config: SimulationConfig) -> MatchResult {
        simulateCore(homeClub: &home, awayClub: &away, config: config, resume: nil, pauseAfter: nil).0
    }

    /// A match stopped part-way: everything the engine needs to carry on,
    /// plus the story so far.
    public struct PausedMatch {
        var home: SideState
        var away: SideState
        var events: [MatchEvent]
        var secondHalfStoppage: Int
        var maxMinute: Int
        /// The next minute to be played.
        var minute: Int
        /// The match so far: score, events and stats.
        public var snapshot: MatchResult
        /// Set when play stopped because one of the manager's players is hurt.
        public var stopReason: String?
        public var injuredUserPlayerId: UUID?

        /// The last minute played.
        public var minutePlayed: Int { max(0, minute - 1) }
        public var isExtraTime: Bool { maxMinute > 90 + secondHalfStoppage }
        public var homeOnPitch: [UUID] { home.active.map { $0.player.id } }
        public var awayOnPitch: [UUID] { away.active.map { $0.player.id } }
        public var homeBenchIds: [UUID] { home.bench.map { $0.id } }
        public var awayBenchIds: [UUID] { away.bench.map { $0.id } }
        public var homeSubsRemaining: Int { home.subsRemaining(atMinute: minute, extraTime: isExtraTime) }
        public var awaySubsRemaining: Int { away.subsRemaining(atMinute: minute, extraTime: isExtraTime) }
        public var homeWindowsRemaining: Int { max(0, Tuning.maxWindows + (isExtraTime ? 1 : 0) - home.subWindowsUsed) }
        public var awayWindowsRemaining: Int { max(0, Tuning.maxWindows + (isExtraTime ? 1 : 0) - away.subWindowsUsed) }
        /// Players who have gone off (or been sent off) and cannot return.
        public var unavailableIds: Set<UUID> {
            Set((home.departed + away.departed).map { $0.player.id })
                .union((home.active + away.active).filter { !$0.isOnPitch }.map { $0.player.id })
        }
        public var sentOffIds: Set<UUID> {
            Set((home.active + away.active).filter { $0.isSentOff }.map { $0.player.id })
        }
        /// Players hurt but still on the pitch.
        public var hurtIds: Set<UUID> {
            Set((home.active + away.active).filter { $0.isOnPitch && ($0.mustComeOff || $0.carryingKnock) }.map { $0.player.id })
        }
        /// In-match tiredness (0-100) of everyone on the pitch.
        public var fatigue: [UUID: Double] {
            var map: [UUID: Double] = [:]
            for p in home.active + away.active { map[p.player.id] = p.currentFatigue }
            return map
        }
    }

    /// Plays the first half only. Nothing is written back to the clubs yet.
    public static func playFirstHalf(home: inout Club, away: inout Club, config: SimulationConfig) -> PausedMatch? {
        simulateCore(homeClub: &home, awayClub: &away, config: config, resume: nil, pauseAfter: 45).1
    }

    /// Kicks off and stops at once (before the first minute), for a match
    /// that will be played live a few minutes at a time.
    public static func kickOff(home: inout Club, away: inout Club, config: SimulationConfig) -> PausedMatch? {
        simulateCore(homeClub: &home, awayClub: &away, config: config, resume: nil, pauseAfter: 0).1
    }

    /// Plays a paused match on to `minute` (inclusive) and stops again; or to
    /// the end, writing everything back to the clubs, when the match finishes
    /// first. The clubs' current tactics and elevens are used, so changes made
    /// while paused take effect.
    public static func play(_ paused: PausedMatch, until minute: Int?, home: inout Club, away: inout Club,
                            config: SimulationConfig) -> (MatchResult, PausedMatch?) {
        simulateCore(homeClub: &home, awayClub: &away, config: config, resume: paused, pauseAfter: minute)
    }

    /// Plays the rest of a paused match.
    public static func resume(_ paused: PausedMatch, home: inout Club, away: inout Club, config: SimulationConfig) -> MatchResult {
        simulateCore(homeClub: &home, awayClub: &away, config: config, resume: paused, pauseAfter: nil).0
    }

    // MARK: - Manager's Changes

    /// Brings the side on the pitch into line with the club's chosen eleven:
    /// bench players named in the eleven come on for those left out (while
    /// substitutions remain), and everyone takes the position of his place in
    /// the eleven, so a change of formation or a swap of positions counts.
    private static func applyLineupChanges(
        club: Club,
        side: inout SideState,
        isHome: Bool,
        minute: Int,
        extraTime: Bool,
        events: inout [MatchEvent]
    ) {
        let wanted = club.tactics.startingXI
        let onPitch = Set(side.active.map { $0.player.id })
        let gone = Set(side.departed.map { $0.player.id })
        let benchIds = Set(side.bench.map { $0.id })
        var incoming = wanted.filter { !onPitch.contains($0) && !gone.contains($0) && benchIds.contains($0) }
            .compactMap { id in side.bench.first { $0.id == id } }
        let outgoing = side.active.indices.filter {
            !wanted.contains(side.active[$0].player.id) && side.active[$0].isOnPitch
        }
        for idx in outgoing {
            guard !incoming.isEmpty, side.canSubstitute(atMinute: minute, extraTime: extraTime) else { break }
            let playerIn = incoming.removeFirst()
            let reason: SubReason = side.active[idx].mustComeOff ? .injury : .manager
            substitute(&side, outIndex: idx, incoming: playerIn, club: club, isHome: isHome,
                       minute: minute, reason: reason, events: &events)
        }
        // Everyone takes the position of his place in the chosen eleven. A
        // player who is no longer in it but still out there (sent off, or
        // with no change left to replace him) keeps the place he had.
        var arranged = [ActiveMatchPlayer?](repeating: nil, count: max(side.active.count, wanted.count))
        var leftovers: [ActiveMatchPlayer] = []
        for p in side.active {
            if let i = wanted.firstIndex(of: p.player.id), i < arranged.count, arranged[i] == nil {
                arranged[i] = p
            } else {
                leftovers.append(p)
            }
        }
        for i in arranged.indices where arranged[i] == nil && !leftovers.isEmpty {
            arranged[i] = leftovers.removeFirst()
        }
        side.active = arranged.compactMap { $0 } + leftovers
        assignSlots(&side, formation: club.tactics.formation)
    }

    /// Gives each player on the pitch the position of his place in the eleven.
    private static func assignSlots(_ side: inout SideState, formation: FormationPreset) {
        let positions = formation.defaultPositions
        for idx in side.active.indices {
            let slot = idx < positions.count ? positions[idx] : side.active[idx].player.primaryPosition
            if side.active[idx].slot != slot {
                side.active[idx].slot = slot
                side.active[idx].slotRating = rating(of: side.active[idx].player, in: slot)
            }
        }
    }

    enum SubReason { case manager, injury, fatigue, chasing, protecting, booked, poorForm, tactical }

    private static func substitute(
        _ side: inout SideState,
        outIndex: Int,
        incoming: Player,
        club: Club,
        isHome: Bool,
        minute: Int,
        reason: SubReason,
        events: inout [MatchEvent]
    ) {
        var out = side.active[outIndex]
        out.isSubstitutedOut = true
        side.departed.append(out)
        var fresh = ActiveMatchPlayer(player: incoming, slot: out.slot)
        fresh.currentRating = 6.0
        side.active[outIndex] = fresh
        side.bench.removeAll { $0.id == incoming.id }
        side.registerSubstitution(atMinute: minute)
        // An injury line names the man who replaces him.
        if reason == .injury,
           let i = events.lastIndex(where: { $0.type == .injury && $0.playerId == out.player.id }) {
            events[i].detailText += " " + Commentary.injuryReplacement(incoming: incoming, injured: out.player)
            events[i].shortText += " · \(incoming.displayName) on"
        }
        let text = Commentary.substitution(playerIn: incoming, playerOut: out.player, club: club, minute: minute, reason: reason)
        events.append(MatchEvent(minute: minute, type: .substitution, clubId: club.id, playerId: incoming.id,
                                 assistPlayerId: out.player.id, shortText: text.short, detailText: text.detail, isHomeTeam: isHome))
    }

    // MARK: - Core Simulation Loop

    /// Whether the tie is level: on the night, or on aggregate in a second leg.
    private static func tieIsLevel(_ state: PausedMatch, config: SimulationConfig) -> Bool {
        state.home.goals + config.homeAggregateCarry == state.away.goals + config.awayAggregateCarry
    }

    private static func simulateCore(
        homeClub: inout Club,
        awayClub: inout Club,
        config: SimulationConfig,
        resume: PausedMatch?,
        pauseAfter: Int?
    ) -> (MatchResult, PausedMatch?) {
        CommentaryLines.quiet = !config.narrate
        defer { CommentaryLines.quiet = false }
        var state: PausedMatch
        if var r = resume {
            r.stopReason = nil
            r.injuredUserPlayerId = nil
            let extra = r.isExtraTime
            // Only the manager's own side changes while the match is stopped;
            // the other side's changes are the engine's.
            if homeClub.id == config.userClubId {
                applyLineupChanges(club: homeClub, side: &r.home, isHome: true, minute: r.minute, extraTime: extra, events: &r.events)
            }
            if awayClub.id == config.userClubId {
                applyLineupChanges(club: awayClub, side: &r.away, isHome: false, minute: r.minute, extraTime: extra, events: &r.events)
            }
            state = r
        } else {
            homeClub.ensureTacticalIntegrity()
            awayClub.ensureTacticalIntegrity()
            let stoppage = Int.random(in: 2...6)
            var events: [MatchEvent] = []
            events.append(MatchEvent(
                minute: 1,
                type: .kickOff,
                shortText: config.derbyIntensity > 0
                    ? "Derby day! \(homeClub.name) vs \(awayClub.name) is underway."
                    : "Kick-off! \(homeClub.name) vs \(awayClub.name) is underway.",
                detailText: (config.derbyIntensity > 0
                    ? "A ferocious atmosphere at \(homeClub.stadium) as the referee gets the derby underway. Bragging rights are on the line."
                    : "The referee blows the whistle and the match begins at \(homeClub.stadium).")
                    + " " + config.weather.kickOffLine,
                isHomeTeam: true
            ))
            let empty = MatchResult(homeClubId: homeClub.id, awayClubId: awayClub.id, homeGoals: 0, awayGoals: 0,
                                    matchWeek: config.matchWeek, competition: config.competition, date: config.date, attendance: 0)
            state = PausedMatch(home: SideState(club: homeClub), away: SideState(club: awayClub), events: events,
                                secondHalfStoppage: stoppage, maxMinute: 90 + stoppage, minute: 1, snapshot: empty)
        }

        var minute = state.minute
        if let pauseAfter, pauseAfter < minute {
            state.snapshot = makeResult(state, homeClub: homeClub, awayClub: awayClub, config: config, motm: nil)
            return (state.snapshot, state)
        }

        while minute <= state.maxMinute {
            playMinute(minute, state: &state, homeClub: homeClub, awayClub: awayClub, config: config)

            if minute == 45 {
                let ht = Commentary.halfTimeSummary(home: homeClub, away: awayClub,
                                                    homeGoals: state.home.goals, awayGoals: state.away.goals)
                state.events.append(MatchEvent(minute: 45, type: .halfTime, shortText: ht.short, detailText: ht.detail, isHomeTeam: true))
            }

            // A knockout tie level after 90 minutes (on aggregate, in a
            // second leg) goes to extra time.
            if minute == 90 + state.secondHalfStoppage && config.isKnockout
                && tieIsLevel(state, config: config) && !state.isExtraTime {
                let aggHome = state.home.goals + config.homeAggregateCarry
                let aggAway = state.away.goals + config.awayAggregateCarry
                state.events.append(MatchEvent(
                    minute: minute,
                    type: .extraTimeStart,
                    shortText: config.isSecondLeg
                        ? "EXTRA TIME! Level at \(aggHome)-\(aggAway) on aggregate"
                        : "EXTRA TIME! Scores tied at \(state.home.goals)-\(state.away.goals)",
                    detailText: config.isSecondLeg
                        ? "Two legs could not separate these sides: \(aggHome)-\(aggAway) on aggregate. Thirty more minutes to come, and one more substitution each."
                        : "Ninety minutes could not separate these sides. Thirty more to come, and one more substitution each.",
                    isHomeTeam: true
                ))
                state.maxMinute = minute + 30
            }

            let stopForManager = minute < state.maxMinute && config.pauseForUserDecisions && state.injuredUserPlayerId != nil
            var reachedStop = false
            if let pauseAfter, minute >= pauseAfter, minute < state.maxMinute { reachedStop = true }
            if reachedStop || stopForManager {
                state.minute = minute + 1
                state.snapshot = makeResult(state, homeClub: homeClub, awayClub: awayClub, config: config, motm: nil)
                return (state.snapshot, state)
            }
            minute += 1
        }
        state.minute = minute

        // Penalty shootout if still level after extra time.
        var shootout: (Int, Int)? = nil
        if config.isKnockout && tieIsLevel(state, config: config) {
            shootout = resolvePenaltyShootout(homeClub: homeClub, awayClub: awayClub, state: &state)
        }

        // Final whistle: result-based adjustments to ratings and a little
        // individual variation.
        let finalHome = state.home.goals
        let finalAway = state.away.goals
        finaliseRatings(&state.home, goalsFor: finalHome, goalsAgainst: finalAway)
        finaliseRatings(&state.away, goalsFor: finalAway, goalsAgainst: finalHome)

        let all = state.home.allPlayers + state.away.allPlayers
        let motm = all.filter { $0.minutesPlayed >= 20 || $0.goals > 0 }.max { $0.currentRating < $1.currentRating }
        // The full-time line gives the score; the shootout says who won.
        var ft = Commentary.fullTimeSummary(home: homeClub, away: awayClub, homeGoals: finalHome, awayGoals: finalAway, motm: motm?.player)
        if let shootout {
            let winner = shootout.0 > shootout.1 ? homeClub : awayClub
            ft.short += " \(winner.name) win \(max(shootout.0, shootout.1))-\(min(shootout.0, shootout.1)) on penalties."
            ft.detail += " \(winner.name) go through \(max(shootout.0, shootout.1))-\(min(shootout.0, shootout.1)) on penalties."
        }
        state.events.append(MatchEvent(minute: max(1, minute - 1), type: .fullTime, shortText: ft.short, detailText: ft.detail, isHomeTeam: true))

        // The shootout is stored on its own, not as an extra goal.
        var result = makeResult(state, homeClub: homeClub, awayClub: awayClub, config: config, motm: motm?.player.id)
        result.shootout = shootout.map { PenaltyShootout(home: $0.0, away: $0.1) }

        applyMatchToClub(club: &homeClub, players: state.home.allPlayers, opponentGoals: state.away.goals, motmId: motm?.player.id)
        applyMatchToClub(club: &awayClub, players: state.away.allPlayers, opponentGoals: state.home.goals, motmId: motm?.player.id)
        homeClub.seasonResults.append(result)
        awayClub.seasonResults.append(result)
        return (result, nil)
    }

    /// The match so far as a result: score, events, stats and ratings.
    private static func makeResult(_ state: PausedMatch, homeClub: Club, awayClub: Club, config: SimulationConfig, motm: UUID?) -> MatchResult {
        let total = state.home.possessionMinutes + state.away.possessionMinutes
        let homePoss = total == 0 ? 50.0
            : ((state.home.possessionMinutes / total) * 1000.0).rounded() / 10.0
        func stats(_ side: SideState, _ club: Club, possession: Double) -> MatchStats {
            MatchStats(
                possession: possession,
                shots: side.shots,
                shotsOnTarget: side.shotsOnTarget,
                corners: side.corners,
                fouls: side.fouls,
                offsides: side.offsides,
                passAccuracy: passAccuracy(side, tactics: club.tactics, possession: possession),
                tacklesWon: side.tackles,
                saves: side.saves,
                xG: (side.xG * 100).rounded() / 100
            )
        }
        var ratings: [UUID: Double] = [:]
        for p in state.home.allPlayers + state.away.allPlayers {
            ratings[p.player.id] = (min(10, max(3, p.currentRating)) * 10).rounded() / 10
        }
        return MatchResult(
            homeClubId: homeClub.id, awayClubId: awayClub.id,
            homeGoals: state.home.goals, awayGoals: state.away.goals,
            events: config.isWomen ? state.events.map(Pronouns.feminine) : state.events,
            matchWeek: config.matchWeek, competition: config.competition, date: config.date,
            attendance: homeClub.finances.expectedAttendance(opponentReputation: awayClub.reputation),
            homeStats: stats(state.home, homeClub, possession: homePoss),
            awayStats: stats(state.away, awayClub, possession: ((100.0 - homePoss) * 10).rounded() / 10),
            playerRatings: ratings,
            manOfTheMatch: motm
        )
    }

    /// Pass completion follows the passers and the style: short passing keeps
    /// it tidy, long balls go astray, and the side with the ball passes better.
    private static func passAccuracy(_ side: SideState, tactics: Tactics, possession: Double) -> Double {
        let outfield = side.active.filter { $0.slot != .GK && $0.minutesPlayed > 0 }
        guard !outfield.isEmpty else { return 0 }
        let passing = outfield.reduce(0.0) { $0 + Double($1.player.attributes.passing) } / Double(outfield.count)
        var value = 70.0 + (passing - 60.0) * 0.45
        switch tactics.passingStyle {
        case .short: value += 4
        case .mixed: break
        case .long: value -= 8
        case .direct: value -= 6
        }
        value += (possession - 50.0) * 0.25
        // A fixed figure per match so it does not flicker while paused.
        return (min(93.0, max(58.0, value)) * 10).rounded() / 10
    }

    // MARK: - One Minute of Football

    /// How a side is set up this minute, after the manager's (or for the AI,
    /// the game state's) tactics.
    private struct Setup {
        var attack: Double      // creating chances
        var midfield: Double    // keeping the ball
        var defence: Double     // stopping chances
        var keeper: Double
        var mentality: Int      // 0 defensive ... 4 all-out attack
        var tactics: Tactics
        var pace: Double        // of the forwards, for counter-attacks
        var profile: TacticalProfile
    }

    /// What the eleven on the pitch are good at, for judging how well a
    /// tactical plan suits them and the opponent. Attribute averages on the
    /// 1-99 scale; pressing includes tiredness, so a press fades late on.
    public struct TacticalProfile: Hashable {
        /// Passing, first touch, composure and vision across the outfield.
        public var technique = 60.0
        /// Work rate, stamina, pace and aggression of the midfield and attack.
        public var press = 60.0
        /// Heading, jumping and strength of the forwards.
        public var aerialAttack = 60.0
        /// Heading, jumping and strength of the centre-backs.
        public var aerialDefence = 60.0
        /// Crossing from the wide players.
        public var crossing = 60.0
        /// Pace of the back line.
        public var defensivePace = 60.0
        /// Positioning, marking and concentration of the defenders and holding midfielders.
        public var organisation = 60.0
        /// Shooting from distance by the midfield and attack.
        public var longShots = 60.0
        /// Pace of the forwards.
        public var forwardPace = 60.0
    }

    private static func setup(_ side: SideState, club: Club, isHome: Bool, config: SimulationConfig,
                              minute: Int, goalDiff: Int, isUserSide: Bool) -> Setup {
        let coaching = isHome ? config.homeCoachingMultiplier : config.awayCoachingMultiplier
        let venue = (isHome && !config.neutralVenue) ? Tuning.homeAdvantage : 1.0
        var boost = coaching * venue
        // A leader on the pitch lifts a side that is behind.
        if goalDiff < 0, side.active.contains(where: { $0.isOnPitch && $0.player.personality == .leader }) {
            boost *= 1.015
        }
        let bigMatch = config.isKnockout || config.derbyIntensity > 0

        var defSum = 0.0, defW = 0.0, midSum = 0.0, midW = 0.0, attSum = 0.0, attW = 0.0
        var allSum = 0.0, allN = 0.0
        var keeper = 30.0
        var defenders = 0.0, midfielders = 0.0, forwards = 0.0
        var paceSum = 0.0, paceN = 0.0
        var prof = ProfileSums()
        var onPitch = 0
        // Read in place: iterating the array copied every player (retaining
        // each of his strings) twice a minute.
        side.active.withUnsafeBufferPointer { active in
            for i in active.indices where active[i].isOnPitch {
                onPitch += 1
                var skill = active[i].effectiveSkill() * boost
                prof.add(active[i])
                let slot = active[i].slot
                // Build matters: a tall keeper covers more of the goal; strong,
                // solid defenders, holding midfielders and centre-forwards win
                // more of their duels.
                switch slot {
                case .GK: skill *= (1 + active[i].reach) / config.weather.keeperErrorFactor
                case .CB, .CDM, .ST, .CF: skill *= 1 + active[i].presence * 0.5
                default: skill *= 1 + active[i].presence * 0.2
                }
                // Big-game players step up in knockouts and derbies; nervous ones shrink.
                if bigMatch { skill *= active[i].bigMatchFactor }
                switch slot {
                case .GK:
                    keeper = skill
                case .CB, .LB, .RB, .LWB, .RWB:
                    defSum += skill; defW += 1; defenders += 1
                    if slot == .LWB || slot == .RWB { midSum += skill * 0.4; midW += 0.4; attSum += skill * 0.2; attW += 0.2 }
                case .CDM:
                    midSum += skill; midW += 1; defSum += skill * 0.5; defW += 0.5; midfielders += 1; defenders += 0.4
                case .CM:
                    midSum += skill; midW += 1; midfielders += 1
                    attSum += skill * 0.3; attW += 0.3
                case .CAM:
                    midSum += skill * 0.7; midW += 0.7; attSum += skill * 0.7; attW += 0.7; midfielders += 0.7; forwards += 0.4
                case .LM, .RM:
                    midSum += skill * 0.8; midW += 0.8; attSum += skill * 0.5; attW += 0.5; midfielders += 0.8; forwards += 0.2
                case .LW, .RW:
                    attSum += skill; attW += 1; midSum += skill * 0.3; midW += 0.3; forwards += 0.8
                    paceSum += Double(active[i].player.attributes.pace) * active[i].buildPace; paceN += 1
                case .ST, .CF:
                    attSum += skill; attW += 1; forwards += 1
                    paceSum += Double(active[i].player.attributes.pace) * active[i].buildPace; paceN += 1
                }
                if slot != .GK { allSum += skill; allN += 1 }
            }
        }
        let all = allN > 0 ? allSum / allN : 30
        var defence = defW > 0 ? defSum / defW : all * 0.8
        var midfield = midW > 0 ? midSum / midW : all * 0.8
        var attack = attW > 0 ? attSum / attW : all * 0.8
        // Numbers in each line matter as well as quality.
        defence *= 1.0 + 0.035 * (defenders - 4.4)
        midfield *= 1.0 + 0.035 * (midfielders - 3.6)
        attack *= 1.0 + 0.045 * (forwards - 2.0)
        // A man down hurts everywhere, most of all in keeping the ball.
        let numbers = Double(onPitch) / 11.0
        defence *= pow(numbers, 0.9)
        midfield *= pow(numbers, 1.3)
        attack *= pow(numbers, 1.1)

        // An AI side manages the game: chasing it late, sitting on a lead.
        // The user's side plays exactly as the manager set it up.
        var mentality = mentalityIndex(club.tactics.mentality)
        if !isUserSide {
            if goalDiff < 0 && minute >= 82 { mentality += 2 }
            else if goalDiff < 0 && minute >= 65 { mentality += 1 }
            else if goalDiff >= 2 && minute >= 60 { mentality -= 1 }
            else if goalDiff == 1 && minute >= 78 { mentality -= 1 }
            mentality = max(0, min(4, mentality))
        }
        return Setup(attack: attack, midfield: midfield, defence: defence, keeper: keeper, mentality: mentality,
                     tactics: club.tactics, pace: paceN > 0 ? paceSum / paceN : 60, profile: prof.profile)
    }

    /// Running totals for a `TacticalProfile`, filled player by player.
    private struct ProfileSums {
        var tech = 0.0, techN = 0.0, press = 0.0, pressN = 0.0, airA = 0.0, airAN = 0.0
        var airD = 0.0, airDN = 0.0, cross = 0.0, crossN = 0.0, dPace = 0.0, dPaceN = 0.0
        var org = 0.0, orgN = 0.0, longS = 0.0, longSN = 0.0, fPace = 0.0, fPaceN = 0.0

        mutating func add(_ p: ActiveMatchPlayer) {
            guard p.slot != .GK else { return }
            let a = p.player.attributes
            // Tired legs press badly and run in behind slowly.
            let legs = 1.0 - min(100, max(0, p.currentFatigue)) / 100.0 * 0.2
            tech += Double(a.passing + a.firstTouch + a.composure + a.vision) / 4; techN += 1
            let aerial = Double(a.heading + a.jumping + a.strength) / 3
            switch p.slot.category {
            case .defender:
                dPace += Double(a.pace) * legs; dPaceN += 1
                org += Double(a.positioning + a.marking + a.concentration) / 3; orgN += 1
                if p.slot == .CB { airD += aerial; airDN += 1 }
            case .midfielder:
                press += Double(a.workRate + a.stamina + a.pace + a.aggression) / 4 * legs; pressN += 1
                longS += Double(a.longShots); longSN += 1
                if p.slot == .CDM { org += Double(a.positioning + a.marking + a.concentration) / 3; orgN += 1 }
                if p.slot == .CAM { airA += aerial * 0.5; airAN += 0.5 }
            case .forward:
                press += Double(a.workRate + a.stamina + a.pace + a.aggression) / 4 * legs; pressN += 1
                longS += Double(a.longShots); longSN += 1
                fPace += Double(a.pace) * legs; fPaceN += 1
                if p.slot == .ST || p.slot == .CF { airA += aerial; airAN += 1 } else { airA += aerial * 0.4; airAN += 0.4 }
            case .goalkeeper:
                break
            }
            switch p.slot {
            case .LB, .RB, .LWB, .RWB, .LM, .RM, .LW, .RW:
                cross += Double(a.crossing); crossN += 1
            default: break
            }
        }

        var profile: TacticalProfile {
            func avg(_ s: Double, _ n: Double, _ fallback: Double = 55) -> Double { n > 0 ? s / n : fallback }
            return TacticalProfile(technique: avg(tech, techN), press: avg(press, pressN),
                                   aerialAttack: avg(airA, airAN, 50), aerialDefence: avg(airD, airDN, 50),
                                   crossing: avg(cross, crossN, 45), defensivePace: avg(dPace, dPaceN),
                                   organisation: avg(org, orgN), longShots: avg(longS, longSN),
                                   forwardPace: avg(fPace, fPaceN))
        }
    }

    /// The tactical profile of a club's chosen eleven, before kick-off.
    public static func tacticalProfile(of club: Club) -> TacticalProfile {
        setup(SideState(club: club), club: club, isHome: false, config: SimulationConfig(neutralVenue: true),
              minute: 1, goalDiff: 0, isUserSide: true).profile
    }

    /// Compares viable XIs using the engine's positional strengths and the
    /// opponent's prepared shape. Keep other tactical instructions intact.
    static func selectMatchdayLineup(for club: Club, against opponent: Club, isHome: Bool,
                                    config: SimulationConfig) -> Tactics {
        let opposing = setup(SideState(club: opponent), club: opponent, isHome: !isHome,
                             config: config, minute: 1, goalDiff: 0, isUserSide: false)
        let pool = club.availablePlayers.sorted { $0.id.uuidString < $1.id.uuidString }
        guard !pool.isEmpty else {
            var candidate = club
            candidate.autoPickStartingXI()
            return candidate.tactics
        }
        // Cache player/position evaluations across the formation presets.
        let positionScores: [Position: [Double]] = Dictionary(uniqueKeysWithValues: Position.allCases.map { slot in
            let scores: [Double] = pool.map { player in
                let skill = ActiveMatchPlayer(player: player, slot: slot).effectiveSkill()
                let readiness = max(0, 85 - player.matchFitness) * 0.12
                let isKeeper = player.positions.contains(.GK)
                let roleAdjustment = slot == .GK ? (isKeeper ? 250.0 : 0.0)
                    : (player.primaryPosition == .GK ? -150.0 : 0.0)
                return skill - readiness + roleAdjustment
            }
            return (slot, scores)
        })
        var best = club.tactics
        var bestScore = -Double.infinity
        let original = club.tactics.formation
        for formation in [original] + FormationPreset.allCases.filter({ $0 != original }) {
            let slots = Array(formation.defaultPositions.prefix(pool.count))
            let assignment = LineupAssignment.bestPlayers(for: slots.map { positionScores[$0] ?? [] })
            var candidate = club
            candidate.tactics.formation = formation
            candidate.tactics.startingXI = assignment.map { pool[$0].id }
            candidate.tactics.substitutes = []
            let own = setup(SideState(club: candidate), club: candidate, isHome: isHome,
                            config: config, minute: 1, goalDiff: 0, isUserSide: true)
            let share = possessionShare(own, opposing)
            let score = projectedThreat(own, against: opposing, possession: share)
                - projectedThreat(opposing, against: own, possession: 1 - share)

            if score > bestScore + 0.0001 {
                best = candidate.tactics
                bestScore = score
            }
        }

        let starters = Set(best.startingXI)
        var remaining = pool.indices.filter { !starters.contains(pool[$0].id) }
        if let keeper = remaining.filter({ pool[$0].positions.contains(.GK) })
            .max(by: { positionScores[.GK]![$0] < positionScores[.GK]![$1] }) {
            best.substitutes.append(pool[keeper].id)
            remaining.removeAll { $0 == keeper }
        }

        // Cover the outfield roles. Extra specialists have less value once
        // their position already has a strong replacement on the bench.
        let roles = Position.allCases.filter { $0 != .GK && best.formation.defaultPositions.contains($0) }
        var coverage = roles.map { _ in 0.0 }
        while best.substitutes.count < 7, !remaining.isEmpty {
            let outfield = remaining.filter { pool[$0].primaryPosition != .GK }
            func benchValue(_ index: Int) -> Double {
                let scores = roles.enumerated().map { offset, slot in
                    max(0, positionScores[slot]![index] - coverage[offset])
                }
                return (scores.max() ?? 0) + scores.reduce(0, +) * 0.25
                    + Double(pool[index].overall) * 0.05
            }
            let eligible = outfield.isEmpty ? remaining : outfield
            guard let pick = eligible.max(by: { benchValue($0) < benchValue($1) }) else { break }
            best.substitutes.append(pool[pick].id)
            remaining.removeAll { $0 == pick }
            for (index, slot) in roles.enumerated() {
                coverage[index] = max(coverage[index], positionScores[slot]![pick])
            }
        }
        var selected = club
        selected.tactics = best
        selected.updateLineupRoles()
        return selected.tactics
    }

    /// The projected change in goal difference per match from playing each
    /// style instead of the balanced approach, with this eleven against this
    /// opponent as it is set up.
    public static func styleOutlook(for club: Club, against opponent: Club, isHome: Bool,
                                    config: SimulationConfig = SimulationConfig()) -> [PlayStyle: Double] {
        // The match is judged at three moments, with legs tiring in between:
        // a pressing game that wins the first half can be paid for in the
        // last twenty minutes, and the outlook has to see that.
        let checkpoints = [1, 45, 78]
        // Tiredness builds at a steady rate per player, so the state at each
        // checkpoint is worked out directly instead of minute by minute.
        func states(_ base: SideState, tactics: Tactics) -> [SideState] {
            let drain = fatigueDrain(tactics)
            let rates = base.active.map { fatiguePerMinute($0, drain: drain) }
            return checkpoints.map { checkpoint in
                var side = base
                for idx in side.active.indices {
                    side.active[idx].currentFatigue = min(100.0, rates[idx] * Double(checkpoint - 1))
                }
                return side
            }
        }
        let opposingStates = states(SideState(club: opponent), tactics: opponent.tactics)
        let opposing = zip(checkpoints, opposingStates).map { minute, side in
            setup(side, club: opponent, isHome: !isHome, config: config, minute: minute, goalDiff: 0, isUserSide: true)
        }
        let ownBase = SideState(club: club)
        var cache: [Double: [SideState]] = [:]
        func edge(_ style: PlayStyle) -> Double {
            var candidate = club
            style.apply(to: &candidate.tactics)
            let drain = fatigueDrain(candidate.tactics)
            let ownStates = cache[drain] ?? states(ownBase, tactics: candidate.tactics)
            cache[drain] = ownStates
            var total = 0.0
            for (i, side) in ownStates.enumerated() {
                let own = setup(side, club: candidate, isHome: isHome, config: config, minute: checkpoints[i], goalDiff: 0, isUserSide: true)
                let share = possessionShare(own, opposing[i])
                total += projectedThreat(own, against: opposing[i], possession: share)
                    - projectedThreat(opposing[i], against: own, possession: 1 - share)
            }
            return total / Double(checkpoints.count) * 90
        }
        let base = edge(.balanced)
        var outlook: [PlayStyle: Double] = [:]
        for style in PlayStyle.allCases where style != .balanced {
            outlook[style] = (edge(style) - base) * Tuning.outlookToGoals + Tuning.styleCorrection(style)
        }
        outlook[.balanced] = 0
        return outlook
    }

    /// An AI manager's choice of style for a match: what suits the squad
    /// against this opponent, with a lean towards the club's own philosophy
    /// so that not every side plays the same way.
    public static func chooseAIStyle(for club: Club, against opponent: Club, isHome: Bool,
                                     config: SimulationConfig = SimulationConfig()) -> PlayStyle {
        let outlook = styleOutlook(for: club, against: opponent, isHome: isHome, config: config)
        let favourite = PlayStyle.philosophy(of: club)
        return PlayStyle.allCases.max { a, b in
            // Few managers park the bus unless they must.
            func score(_ s: PlayStyle) -> Double {
                (outlook[s] ?? 0) + (s == favourite ? 0.05 : 0) - (s == .parkTheBus ? 0.11 : 0) + Double.random(in: 0..<0.04)
            }
            let sa = score(a), sb = score(b)
            return sa < sb
        } ?? favourite
    }

    /// The manager's usual way of playing, for a match nobody is following:
    /// his philosophy, a counter-attack or a deep block when the opponent is
    /// far bigger, and now and then the balanced approach.
    public static func quickAIStyle(for club: Club, against opponent: Club) -> PlayStyle {
        let gap = opponent.reputation - club.reputation
        if gap >= 18 { return Double.random(in: 0..<1) < 0.5 ? .parkTheBus : .counterAttack }
        if gap >= 10 && Double.random(in: 0..<1) < 0.4 { return .counterAttack }
        return Double.random(in: 0..<1) < 0.2 ? .balanced : PlayStyle.philosophy(of: club)
    }

    private static func mentalityIndex(_ m: Mentality) -> Int {
        switch m {
        case .defensive: return 0
        case .cautious: return 1
        case .balanced: return 2
        case .attacking: return 3
        case .allOutAttack: return 4
        }
    }

    /// (chances made, chances conceded, exposure to counter-attacks)
    private static let mentalityEffects: [(make: Double, concede: Double, exposure: Double)] = [
        (0.72, 0.765, 0.45), (0.86, 0.88, 0.72), (1.0, 1.0, 1.0), (1.12, 1.125, 1.35), (1.24, 1.27, 1.8)
    ]

    private static func softCap(_ ratio: Double, _ cap: Double) -> Double {
        exp(cap * tanh(log(max(0.01, ratio)) / cap))
    }

    /// How well a tactical choice suits a side's players against this
    /// opponent, from -1 (it will backfire) to +1 (made for it). Every
    /// comparison is between like attributes, or offset so that an average
    /// side against an average side scores about zero.
    private enum Fit {
        static func edge(_ x: Double, _ y: Double) -> Double { max(-1, min(1, (x - y) / 10)) }

        /// Playing through the lines: technique against the opponent's press.
        static func shortPassing(_ s: Setup, against o: Setup) -> Double {
            let pressure: Double
            switch o.tactics.pressing { case .low: pressure = -6; case .medium: pressure = 0; case .high: pressure = 5 }
            return edge(s.profile.technique, o.profile.press + Tuning.pressTechniqueOffset + pressure)
        }
        /// Big men up top against the centre-backs.
        static func longBall(_ s: Setup, against o: Setup) -> Double {
            edge(s.profile.aerialAttack, o.profile.aerialDefence + Tuning.aerialOffset)
        }
        /// Balls in behind: forward pace against defensive pace, and a high
        /// line leaves more room to run into.
        static func direct(_ s: Setup, against o: Setup) -> Double {
            var f = edge(s.profile.forwardPace, o.profile.defensivePace + Tuning.paceOffset)
            switch o.tactics.pressing { case .low: f -= 0.35; case .medium: break; case .high: f += 0.35 }
            return max(-1, min(1, f))
        }
        /// Crossing for headers, best against a narrow defence.
        static func wide(_ s: Setup, against o: Setup) -> Double {
            var f = edge((s.profile.crossing + s.profile.aerialAttack) / 2, o.profile.aerialDefence + Tuning.crossingOffset)
            if o.tactics.width == .narrow { f += 0.3 } else if o.tactics.width == .wide { f -= 0.15 }
            return max(-1, min(1, f))
        }
        /// Combinations through the middle, hardest against a compact block.
        static func narrow(_ s: Setup, against o: Setup) -> Double {
            var f = edge(s.profile.technique, o.profile.organisation + Tuning.organisationOffset)
            if o.tactics.width == .narrow { f -= 0.3 } else if o.tactics.width == .wide { f += 0.2 }
            if o.tactics.pressing == .low { f -= 0.2 }
            return max(-1, min(1, f))
        }
        static func fastTempo(_ s: Setup, against o: Setup) -> Double {
            edge(s.profile.forwardPace, o.profile.defensivePace + Tuning.paceOffset)
        }
        static func slowTempo(_ s: Setup, against o: Setup) -> Double {
            edge(s.profile.technique, o.profile.press + Tuning.pressTechniqueOffset)
        }
        /// The press: energy against the opponent's composure on the ball. A
        /// long or direct game goes over it.
        static func highPress(_ s: Setup, against o: Setup) -> Double {
            var f = edge(s.profile.press + Tuning.pressTechniqueOffset, o.profile.technique)
            switch o.tactics.passingStyle {
            case .long: f -= 0.5
            case .direct: f -= 0.25
            case .short: f += 0.15
            case .mixed: break
            }
            return max(-1, min(1, f))
        }
        /// A deep block: organisation against crossing and long shots.
        static func lowBlock(_ s: Setup, against o: Setup) -> Double {
            edge(s.profile.organisation + Tuning.organisationOffset, (o.profile.crossing + o.profile.longShots) / 2 + Tuning.lowBlockOffset)
        }
    }

    private static func possessionShare(_ home: Setup, _ away: Setup) -> Double {
        func possessionStrength(_ s: Setup, _ o: Setup) -> Double {
            var v = s.midfield
            switch s.tactics.passingStyle {
            case .short: v *= 1.0 + 0.08 * Fit.shortPassing(s, against: o)
            case .mixed: break
            case .long: v *= 0.98
            case .direct: v *= 0.98
            }
            switch s.tactics.pressing {
            case .low: v *= 0.96
            case .medium: break
            case .high: v *= 1.01 + 0.07 * Fit.highPress(s, against: o)
            }
            switch s.tactics.tempo { case .slow: v *= 1.01; case .normal: break; case .fast: v *= 0.99 }
            v *= 1.0 + 0.01 * Double(s.mentality - 2)   // attacking sides commit more men forward on the ball
            return max(1, v)
        }
        let ratio = pow(possessionStrength(home, away) / possessionStrength(away, home), Tuning.possessionExponent)
        let logit = Tuning.possessionCap * tanh(log(ratio) / Tuning.possessionCap)
        return min(0.77, max(0.23, 1.0 / (1.0 + exp(-logit))))
    }

    private static func projectedThreat(_ att: Setup, against def: Setup, possession: Double) -> Double {
        let attack = attackingProfile(att, def)
        let shotQuality = pow(attack.ratio, 0.9) * exp(attack.xgShift)
        let counterRatio = softCap((att.attack * 0.7 + att.midfield * 0.3) / max(1, def.defence * 0.8 + def.midfield * 0.2), Tuning.threatCap)
        let counterQuality = pow(counterRatio, 0.9) * exp(0.45)
        let openPlay = possession * attack.shotChance * shotQuality
        let counter = (1 - possession) * counterChance(possessing: def, countering: att) * counterQuality
        return (openPlay + counter) * goalkeeperConversionFactor(def.keeper)
    }

    private static func playMinute(_ minute: Int, state: inout PausedMatch, homeClub: Club, awayClub: Club, config: SimulationConfig) {
        let userIsHome = homeClub.id == config.userClubId
        let userIsAway = awayClub.id == config.userClubId

        // Legs tire.
        updateFatigue(&state.home, tactics: homeClub.tactics, weather: config.weather)
        updateFatigue(&state.away, tactics: awayClub.tactics, weather: config.weather)

        // Injuries that cannot wait, and substitutions.
        handleForcedChanges(&state, homeClub: homeClub, awayClub: awayClub, minute: minute, config: config)
        let extraTime = state.isExtraTime
        let homeGoalsNow = state.home.goals
        let awayGoalsNow = state.away.goals
        if !userIsHome || autoSubsAllowed(config, minute: minute) {
            aiSubstitutions(&state.home, opponentGoals: awayGoalsNow, club: homeClub, isHome: true, minute: minute,
                            extraTime: extraTime, aggression: userIsHome ? config.userAutoSubAggression : .balanced,
                            events: &state.events)
        }
        if !userIsAway || autoSubsAllowed(config, minute: minute) {
            aiSubstitutions(&state.away, opponentGoals: homeGoalsNow, club: awayClub, isHome: false, minute: minute,
                            extraTime: extraTime, aggression: userIsAway ? config.userAutoSubAggression : .balanced,
                            events: &state.events)
        }

        let home = setup(state.home, club: homeClub, isHome: true, config: config, minute: minute,
                         goalDiff: state.home.goals - state.away.goals, isUserSide: userIsHome)
        let away = setup(state.away, club: awayClub, isHome: false, config: config, minute: minute,
                         goalDiff: state.away.goals - state.home.goals, isUserSide: userIsAway)

        let homeShare = possessionShare(home, away)
        let homeHasBall = Double.random(in: 0..<1) < homeShare
        if homeHasBall {
            state.home.possessionMinutes += 1; state.away.defendingMinutes += 1
        } else {
            state.away.possessionMinutes += 1; state.home.defendingMinutes += 1
        }

        // Only the side in front eases off, and a far stronger side hardly
        // does at all: a top team at home to a lower-league side can run up
        // a cricket score.
        func marginModifier(attackerIsHome: Bool, att: Setup, def: Setup) -> Double {
            let lead = attackerIsHome ? state.home.goals - state.away.goals : state.away.goals - state.home.goals
            guard lead >= 2 else { return 1.0 }
            let base: Double = lead >= 4 ? 0.5 : lead == 3 ? 0.62 : 0.8
            let gulf = log(max(1, att.attack * 0.6 + att.midfield * 0.4) / max(1, def.defence * 0.7 + def.midfield * 0.3))
            let relief = min(1.0, max(0.0, (gulf - 0.1) / 0.3))
            return base + (1.0 - base) * relief * 0.6
        }
        let margin = abs(state.home.goals - state.away.goals)

        // Worked out before the call: reading state inside the argument list
        // would overlap with passing it inout.
        let easing = homeHasBall ? marginModifier(attackerIsHome: true, att: home, def: away)
                                 : marginModifier(attackerIsHome: false, att: away, def: home)
        if homeHasBall {
            attackingMinute(attackerIsHome: true, att: home, def: away, state: &state, homeClub: homeClub, awayClub: awayClub,
                            minute: minute, config: config, marginModifier: easing)
        } else {
            attackingMinute(attackerIsHome: false, att: away, def: home, state: &state, homeClub: homeClub, awayClub: awayClub,
                            minute: minute, config: config, marginModifier: easing)
        }

        // Colour from the stands: every so often, a line about the game and
        // the crowd (these lines were written but never used before).
        if minute > 3 && minute < 90 && Double.random(in: 0..<1) < 0.05 {
            let line = Commentary.atmosphere(homeClub: homeClub, awayClub: awayClub, minute: minute,
                                             homeGoals: state.home.goals, awayGoals: state.away.goals)
            state.events.append(MatchEvent(minute: minute, type: .commentary, shortText: line.short,
                                           detailText: line.detail, isHomeTeam: true))
        }

        // Knocks and strains.
        checkInjuries(&state.home, club: homeClub, isHome: true, minute: minute, config: config, events: &state.events)
        checkInjuries(&state.away, club: awayClub, isHome: false, minute: minute, config: config, events: &state.events)

        // A late lead brings out the time-wasting (and the odd booking for it).
        if minute >= 75 && margin >= 1 && Double.random(in: 0..<1) < 0.004 {
            if state.home.goals > state.away.goals {
                bookForTimeWasting(&state.home, club: homeClub, isHome: true, minute: minute, events: &state.events)
            } else {
                bookForTimeWasting(&state.away, club: awayClub, isHome: false, minute: minute, events: &state.events)
            }
        }

        // Did the manager's player just get hurt? Stop for him (live matches).
        if config.pauseForUserDecisions {
            let userSide: SideState? = userIsHome ? state.home : (userIsAway ? state.away : nil)
            if let side = userSide, let hurt = side.active.first(where: { $0.isOnPitch && $0.mustComeOff && !$0.managerTold }) {
                state.injuredUserPlayerId = hurt.player.id
                state.stopReason = "\(hurt.player.fullName) can't carry on. Choose who replaces him."
                if userIsHome {
                    if let i = state.home.active.firstIndex(where: { $0.player.id == hurt.player.id }) { state.home.active[i].managerTold = true }
                } else if let i = state.away.active.firstIndex(where: { $0.player.id == hurt.player.id }) {
                    state.away.active[i].managerTold = true
                }
            }
        }
    }

    private static func autoSubsAllowed(_ config: SimulationConfig, minute: Int) -> Bool {
        switch config.userAutoSubs {
        case .off: return false
        case .halfTime: return minute == 46
        case .secondHalf: return minute >= 60
        case .throughout: return minute >= 46
        }
    }

    private static func attackingProfile(_ att: Setup, _ def: Setup)
        -> (ratio: Double, shotChance: Double, xgShift: Double, corners: Double, offsides: Double) {
        let attTactics = att.tactics
        let defTactics = def.tactics
        let attM = mentalityEffects[att.mentality]
        let defM = mentalityEffects[def.mentality]

        let threat = att.attack * 0.6 + att.midfield * 0.4
        let resist = def.defence * 0.7 + def.midfield * 0.3
        let r = softCap(threat / max(1, resist), Tuning.threatCap)

        // Tactical shape of the attack and of the defence. Each choice is a
        // trade-off whose pay-off depends on the players and the opponent
        // (see `Fit`): in a vacuum no style is better than another.
        var shotMod = 1.0, xgShift = 0.0, cornerMod = 1.0, offsideMod = 1.0
        switch attTactics.passingStyle {
        case .short:
            let f = Fit.shortPassing(att, against: def)
            shotMod *= 0.94 + 0.11 * f; xgShift += 0.05 + 0.10 * f
        case .mixed: break
        case .long:
            let f = Fit.longBall(att, against: def)
            shotMod *= 1.08 + 0.11 * f; xgShift += -0.06 + 0.12 * f; cornerMod *= 1.1
        case .direct:
            let f = Fit.direct(att, against: def)
            shotMod *= 1.07 + 0.11 * f; xgShift += -0.05 + 0.13 * f; offsideMod *= 1.25
        }
        switch attTactics.width {
        case .wide:
            let f = Fit.wide(att, against: def)
            shotMod *= 1.015 + 0.08 * f; xgShift += -0.04 + 0.09 * f; cornerMod *= 1.25
        case .normal: break
        case .narrow:
            let f = Fit.narrow(att, against: def)
            shotMod *= 0.97 + 0.08 * f; xgShift += 0.03 + 0.09 * f; cornerMod *= 0.8
        }
        switch attTactics.tempo {
        case .fast:
            let f = Fit.fastTempo(att, against: def)
            shotMod *= 1.10 + 0.08 * f; xgShift += -0.045 + 0.08 * f; offsideMod *= 1.2
        case .normal: break
        case .slow:
            let f = Fit.slowTempo(att, against: def)
            shotMod *= 0.88 + 0.08 * f; xgShift += 0.07 + 0.08 * f; offsideMod *= 0.8
        }
        switch defTactics.pressing {
        case .low:
            // A deep block gives up shots, but from poor angles, unless the
            // attack can cross or shoot from distance.
            let f = Fit.lowBlock(def, against: att)
            shotMod *= 1.07 - 0.06 * f; xgShift -= 0.12 + 0.08 * f; offsideMod *= 0.7
        case .medium: break
        case .high:
            // A working press stifles the build-up; a beaten one leaves acres.
            let f = Fit.highPress(def, against: att)
            shotMod *= 0.95 - 0.11 * f; xgShift += 0.03 - 0.12 * f; offsideMod *= 1.35
        }
        switch defTactics.width {
        case .wide: shotMod *= 1.03
        case .normal: break
        case .narrow: shotMod *= 0.96; cornerMod *= 1.1
        }

        let pShot = Tuning.shotBase * pow(r, Tuning.shotExponent) * attM.make * defM.concede * shotMod
        return (r, pShot, xgShift, cornerMod, offsideMod)
    }

    private static func counterChance(possessing: Setup, countering: Setup) -> Double {
        var chance = Tuning.counterBase * mentalityEffects[possessing.mentality].exposure
        chance *= pow(max(40, countering.pace) / 70.0, 2)
        if countering.mentality <= 1 { chance *= 1.2 }
        if countering.tactics.passingStyle == .direct { chance *= 1.2 }
        if countering.tactics.pressing == .low { chance *= 1.1 }
        // Winning the ball high up the pitch is a chance in itself.
        if countering.tactics.pressing == .high {
            chance *= 1.0 + 0.5 * Fit.highPress(countering, against: possessing)
        }
        // Playing out from the back against a press that is too good for you.
        if possessing.tactics.passingStyle == .short {
            chance *= 1.0 + 0.8 * max(0, -Fit.shortPassing(possessing, against: countering))
        }
        // A high line is a gift to quick forwards.
        if possessing.tactics.pressing == .high {
            chance *= 1.0 + 0.2 * max(0, Fit.edge(countering.profile.forwardPace, possessing.profile.defensivePace + Tuning.paceOffset))
        }
        switch possessing.tactics.tempo {
        case .slow: chance *= 0.9      // patient sides keep men behind the ball
        case .normal: break
        case .fast: chance *= 1.05
        }
        return chance
    }

    private static func goalkeeperConversionFactor(_ keeper: Double) -> Double {
        min(1.3, max(0.72, 1.0 - (keeper - 65.0) * 0.01))
    }

    private static func attackingMinute(
        attackerIsHome: Bool,
        att: Setup,
        def: Setup,
        state: inout PausedMatch,
        homeClub: Club,
        awayClub: Club,
        minute: Int,
        config: SimulationConfig,
        marginModifier: Double
    ) {
        let defTactics = def.tactics
        let (r, pShot, xgShift, cornerMod, offsideMod) = attackingProfile(att, def)
        if Double.random(in: 0..<1) < pShot * marginModifier * config.weather.shotFactor {
            openPlayShot(attackerIsHome: attackerIsHome, ratio: r, xgShift: xgShift, isCounter: false,
                         state: &state, homeClub: homeClub, awayClub: awayClub, minute: minute, keeper: def.keeper)
        } else {
            // Possession won back: a little credit to a defender or midfielder.
            if attackerIsHome { creditDefensiveAction(&state.away) } else { creditDefensiveAction(&state.home) }
        }

        // Corners from pressure.
        if Double.random(in: 0..<1) < Tuning.cornerPerMinute * cornerMod {
            corner(attackerIsHome: attackerIsHome, state: &state, homeClub: homeClub, awayClub: awayClub, minute: minute,
                   keeper: def.keeper)
        }

        if Double.random(in: 0..<1) < Tuning.offsidePerMinute * offsideMod {
            if attackerIsHome { state.home.offsides += 1 } else { state.away.offsides += 1 }
            // Some offsides are worth a line of commentary.
            let side = attackerIsHome ? state.home : state.away
            if Double.random(in: 0..<1) < 0.3,
               let runner = side.active.filter({ $0.isOnPitch && $0.slot.category != .goalkeeper && $0.slot.category != .defender }).randomElement() {
                let club = attackerIsHome ? homeClub : awayClub
                state.events.append(MatchEvent(minute: minute, type: .commentary, clubId: club.id, playerId: runner.player.id,
                                               shortText: "Offside: \(runner.player.displayName) \(minute)'",
                                               detailText: CommentaryLines.offside(attacker: runner.player, club: club).randomElement()!,
                                               isHomeTeam: attackerIsHome))
            }
        }

        // Counter-attack: a side committed forward leaves space behind.
        let counter = counterChance(possessing: att, countering: def)
        if Double.random(in: 0..<1) < counter * marginModifier {
            let counterRatio = softCap((def.attack * 0.7 + def.midfield * 0.3) / max(1, att.defence * 0.8 + att.midfield * 0.2), Tuning.threatCap)
            openPlayShot(attackerIsHome: !attackerIsHome, ratio: counterRatio, xgShift: 0.45, isCounter: true,
                         state: &state, homeClub: homeClub, awayClub: awayClub, minute: minute, keeper: att.keeper)
        }

        // Fouls by the side without the ball.
        var foulChance = Tuning.foulPerMinute
        switch defTactics.pressing { case .low: foulChance *= 0.85; case .medium: break; case .high: foulChance *= 1.07 }
        foulChance += Double(config.derbyIntensity) * 0.03
        foulChance *= config.weather.foulFactor
        if Double.random(in: 0..<1) < foulChance {
            foul(defendingIsHome: !attackerIsHome, state: &state, homeClub: homeClub, awayClub: awayClub, minute: minute,
                 keeper: def.keeper, config: config)
        }
    }

    private static func creditDefensiveAction(_ side: inout SideState) {
        guard Double.random(in: 0..<1) < 0.36 else { return }
        side.tackles += 1
        // One defender or midfielder at random, picked without building a
        // list (this runs in most minutes of every match).
        var chosen: Int?
        var seen = 0
        for i in side.active.indices where side.active[i].isOnPitch {
            let category = side.active[i].slot.category
            guard category == .defender || category == .midfielder else { continue }
            seen += 1
            if Int.random(in: 0..<seen) == 0 { chosen = i }
        }
        guard let idx = chosen else { return }
        side.active[idx].currentRating += 0.03
    }

    // MARK: Shots

    /// Weighted by position and finishing: strikers take most of the shots,
    /// midfielders some, defenders few, the goalkeeper none.
    /// How likely a player is to be the one taking a shot: strikers take
    /// most, midfielders some, defenders few, the goalkeeper none.
    static func shooterWeight(_ p: ActiveMatchPlayer, header: Bool = false) -> Double {
        let positionWeight: Double
        switch p.slot {
        case .ST, .CF: positionWeight = 4.5
        case .LW, .RW, .CAM: positionWeight = 3
        case .LM, .RM, .CM: positionWeight = 1.5
        case .CDM: positionWeight = 0.7
        case .LWB, .RWB: positionWeight = 0.6
        case .CB: positionWeight = header ? 2.5 : 0.35
        case .LB, .RB: positionWeight = 0.4
        case .GK: positionWeight = 0
        }
        let skill = header
            ? Double(p.player.attributes.heading + p.player.attributes.jumping) / 140.0 * (1 + p.player.aerialBonus)
            : Double(p.player.attributes.shooting + p.player.attributes.offTheBall) / 140.0
        return positionWeight * pow(max(0.3, skill), 2) * (1 - p.currentFatigue / 250)
    }

    private static func pickShooter(_ side: SideState, header: Bool = false, excluding excluded: Int? = nil) -> Int? {
        let candidates = side.active.indices.filter { $0 != excluded && side.active[$0].isOnPitch && side.active[$0].slot != .GK }
        guard !candidates.isEmpty else { return nil }
        func weight(_ p: ActiveMatchPlayer) -> Double { shooterWeight(p, header: header) }
        let weights = candidates.map { weight(side.active[$0]) }
        let total = weights.reduce(0, +)
        guard total > 0 else { return candidates.randomElement() }
        var roll = Double.random(in: 0..<total)
        for (i, w) in zip(candidates, weights) {
            roll -= w
            if roll < 0 { return i }
        }
        return candidates.last
    }

    /// How likely a player is to set a chance up.
    static func creatorWeight(_ p: ActiveMatchPlayer) -> Double {
        let positionWeight: Double
        switch p.slot {
        case .CAM, .LW, .RW: positionWeight = 3
        case .LM, .RM, .CM, .LWB, .RWB: positionWeight = 2
        // Strikers lay goals off for each other too: a 30-goal forward
        // usually has eight or ten assists, not one.
        case .ST, .CF: positionWeight = 2.6
        case .LB, .RB, .CDM: positionWeight = 1
        case .CB: positionWeight = 0.3
        case .GK: positionWeight = 0
        }
        let skill = Double(p.player.attributes.passing + p.player.attributes.vision + p.player.attributes.crossing) / 210.0
        return positionWeight * pow(max(0.3, skill), 2)
    }

    private static func pickCreator(_ side: SideState, excluding shooter: Int) -> Int? {
        let candidates = side.active.indices.filter { $0 != shooter && side.active[$0].isOnPitch && side.active[$0].slot != .GK }
        guard !candidates.isEmpty else { return nil }
        func weight(_ p: ActiveMatchPlayer) -> Double { creatorWeight(p) }
        let weights = candidates.map { weight(side.active[$0]) }
        let total = weights.reduce(0, +)
        guard total > 0 else { return candidates.randomElement() }
        var roll = Double.random(in: 0..<total)
        for (i, w) in zip(candidates, weights) {
            roll -= w
            if roll < 0 { return i }
        }
        return candidates.last
    }

    private static func gaussian() -> Double {
        let u = max(1e-9, Double.random(in: 0..<1))
        let v = Double.random(in: 0..<1)
        return sqrt(-2 * log(u)) * cos(2 * .pi * v)
    }

    private static func keeperIndex(_ side: SideState) -> Int? {
        side.active.firstIndex { $0.isOnPitch && $0.slot == .GK } ?? side.active.firstIndex { $0.isOnPitch }
    }

    private static func openPlayShot(
        attackerIsHome: Bool,
        ratio: Double,
        xgShift: Double,
        isCounter: Bool,
        state: inout PausedMatch,
        homeClub: Club,
        awayClub: Club,
        minute: Int,
        keeper: Double
    ) {
        let attackingClub = attackerIsHome ? homeClub : awayClub
        let defendingClub = attackerIsHome ? awayClub : homeClub
        var attSide = attackerIsHome ? state.home : state.away
        var defSide = attackerIsHome ? state.away : state.home
        defer {
            if attackerIsHome { state.home = attSide; state.away = defSide } else { state.away = attSide; state.home = defSide }
        }
        guard let shooterIdx = pickShooter(attSide) else { return }
        let creatorIdx = Double.random(in: 0..<1) < 0.78 ? pickCreator(attSide, excluding: shooterIdx) : nil
        let shooter = attSide.active[shooterIdx].player

        var xg = exp(log(Tuning.xgMedian) + 0.9 * log(ratio) + xgShift + gaussian() * Tuning.xgSpread)
        // Defenders and deep midfielders mostly shoot from distance.
        if [.defender, .midfielder].contains(attSide.active[shooterIdx].slot.category) && attSide.active[shooterIdx].slot != .CAM {
            xg *= 0.7
        }
        xg = min(0.75, max(0.01, xg))
        attSide.shots += 1
        attSide.xG += xg
        attSide.active[shooterIdx].currentRating += 0.05
        if let c = creatorIdx { attSide.active[c].currentRating += 0.06 }

        // Blocked by a defender.
        let blockRate = Tuning.blockRate * (isCounter ? 0.5 : 1.0)
        if Double.random(in: 0..<1) < blockRate {
            if let blocker = defSide.active.indices.filter({ defSide.active[$0].isOnPitch && defSide.active[$0].slot.category == .defender }).randomElement() {
                defSide.active[blocker].currentRating += 0.12
            }
            if Double.random(in: 0..<1) < 0.4 {
                attSide.corners += 1
            }
            if xg > 0.15 {
                let text = Commentary.blockedShot(shooter: shooter, club: attackingClub, defending: defendingClub, minute: minute)
                state.events.append(MatchEvent(minute: minute, type: .chance, clubId: attackingClub.id, playerId: shooter.id,
                                               shortText: text.short, detailText: text.detail, isHomeTeam: attackerIsHome))
            }
            return
        }

        let finishing = Double(shooter.attributes.shooting) * 0.6 + Double(shooter.attributes.composure) * 0.4
        let finish = min(1.3, max(0.7, 1.0 + (finishing - 65.0) * 0.01))
        let keeperFactor = goalkeeperConversionFactor(keeper)
        let pGoal = min(0.95, xg / (1.0 - blockRate) * finish * keeperFactor)
        let gkIdx = keeperIndex(defSide)

        if Double.random(in: 0..<1) < pGoal {
            // VAR: now and then the goal is ruled out (offside, handball, a
            // foul in the build-up).
            if Double.random(in: 0..<1) < 0.05 {
                attSide.shots -= 1
                attSide.xG -= xg
                attSide.active[shooterIdx].currentRating -= 0.05
                if let c = creatorIdx { attSide.active[c].currentRating -= 0.06 }
                let line = CommentaryLines.varGoalDisallowed(scorer: shooter, club: attackingClub).randomElement()!
                state.events.append(MatchEvent(minute: minute, type: .varDecision, clubId: attackingClub.id, playerId: shooter.id,
                                               shortText: "VAR: \(shooter.displayName)'s goal disallowed \(minute)'",
                                               detailText: line, isHomeTeam: attackerIsHome))
                return
            }
            attSide.goals += 1
            attSide.shotsOnTarget += 1
            attSide.active[shooterIdx].goals += 1
            attSide.active[shooterIdx].currentRating += 1.0
            var assister: Player? = nil
            if let c = creatorIdx {
                attSide.active[c].assists += 1
                attSide.active[c].currentRating += 0.6
                assister = attSide.active[c].player
            }
            concede(&defSide, keeperIdx: gkIdx)
            let homeGoals = attackerIsHome ? attSide.goals : defSide.goals
            let awayGoals = attackerIsHome ? defSide.goals : attSide.goals
            let text = Commentary.goal(scorer: shooter, assister: assister, club: attackingClub, opponent: defendingClub,
                                       minute: minute, homeGoals: homeGoals, awayGoals: awayGoals, isHome: attackerIsHome,
                                       goalType: isCounter ? .counterAttackBreakaway : nil)
            state.events.append(MatchEvent(minute: minute, type: .goal, clubId: attackingClub.id, playerId: shooter.id,
                                           assistPlayerId: assister?.id, shortText: text.short, detailText: text.detail,
                                           isHomeTeam: attackerIsHome))
            if Double.random(in: 0..<1) < 0.12 {
                state.events.append(MatchEvent(minute: minute, type: .varDecision, clubId: attackingClub.id, playerId: shooter.id,
                                               shortText: "VAR check: goal stands \(minute)'",
                                               detailText: CommentaryLines.varGoalStands(scorer: shooter).randomElement()!,
                                               isHomeTeam: attackerIsHome))
            }
            return
        }

        if Double.random(in: 0..<1) < 0.36 * finish {
            // On target, saved.
            attSide.shotsOnTarget += 1
            attSide.active[shooterIdx].currentRating += 0.08
            defSide.saves += 1
            if let g = gkIdx {
                defSide.active[g].currentRating += xg > 0.25 ? 0.45 : 0.18
            }
            if Double.random(in: 0..<1) < 0.3 { attSide.corners += 1 }
            if xg > 0.12 || Double.random(in: 0..<1) < 0.35 {
                let keeperPlayer = gkIdx.map { defSide.active[$0].player } ?? shooter
                let text = Commentary.save(keeper: keeperPlayer, shooter: shooter, keeperClub: defendingClub, minute: minute,
                                           isHome: !attackerIsHome, quality: xg)
                state.events.append(MatchEvent(minute: minute, type: .shotOnTarget, clubId: attackingClub.id, playerId: shooter.id,
                                               shortText: text.short, detailText: text.detail, isHomeTeam: attackerIsHome))
            }
            return
        }

        // Off target.
        let woodwork = Double.random(in: 0..<1) < 0.05
        if xg > 0.3 { attSide.active[shooterIdx].currentRating -= 0.25 }
        if woodwork || xg > 0.12 || Double.random(in: 0..<1) < 0.25 {
            let text = Commentary.miss(shooter: shooter, club: attackingClub, minute: minute, isWoodwork: woodwork, quality: xg)
            state.events.append(MatchEvent(minute: minute, type: woodwork ? .woodwork : .chanceMissed, clubId: attackingClub.id,
                                           playerId: shooter.id, shortText: text.short, detailText: text.detail,
                                           isHomeTeam: attackerIsHome))
        }
    }

    /// A goal against: the keeper and the back line take the blame.
    private static func concede(_ side: inout SideState, keeperIdx: Int?) {
        if let g = keeperIdx { side.active[g].currentRating -= 0.3 }
        for i in side.active.indices where side.active[i].isOnPitch {
            switch side.active[i].slot.category {
            case .defender: side.active[i].currentRating -= 0.2
            case .midfielder where side.active[i].slot == .CDM: side.active[i].currentRating -= 0.1
            default: break
            }
        }
    }

    // MARK: Set Pieces

    private static func corner(attackerIsHome: Bool, state: inout PausedMatch, homeClub: Club, awayClub: Club, minute: Int, keeper: Double) {
        let attackingClub = attackerIsHome ? homeClub : awayClub
        let defendingClub = attackerIsHome ? awayClub : homeClub
        var attSide = attackerIsHome ? state.home : state.away
        var defSide = attackerIsHome ? state.away : state.home
        defer {
            if attackerIsHome { state.home = attSide; state.away = defSide } else { state.away = attSide; state.home = defSide }
        }
        attSide.corners += 1
        let onPitch = attSide.active.indices.filter { attSide.active[$0].isOnPitch }
        guard let takerIdx = onPitch.first(where: { attSide.active[$0].player.id == attackingClub.tactics.cornerTaker })
                ?? onPitch.max(by: { attSide.active[$0].player.attributes.crossing < attSide.active[$1].player.attributes.crossing }) else { return }
        // Most corners come to nothing; about three in ten produce a shot.
        guard Double.random(in: 0..<1) < 0.30, let headerIdx = pickShooter(attSide, header: true, excluding: takerIdx) else {
            if Double.random(in: 0..<1) < 0.3 {
                let taker = attSide.active[takerIdx].player
                state.events.append(MatchEvent(minute: minute, type: .corner, clubId: attackingClub.id, playerId: taker.id,
                                               shortText: "Corner: \(attackingClub.name) \(minute)'",
                                               detailText: CommentaryLines.cornerCleared(taker: taker, defending: defendingClub).randomElement()!,
                                               isHomeTeam: attackerIsHome))
            }
            return
        }
        let taker = attSide.active[takerIdx].player
        let target = attSide.active[headerIdx].player
        let delivery = Double(taker.attributes.crossing) / 70.0
        // Height wins headers.
        let aerial = Double(target.attributes.heading + target.attributes.jumping) / 140.0 * (1 + target.aerialBonus)
        var defAerial = 0.0, n = 0.0
        for p in defSide.active where p.isOnPitch && p.slot.category == .defender {
            defAerial += Double(p.player.attributes.heading + p.player.attributes.jumping) / 140.0 * (1 + p.player.aerialBonus); n += 1
        }
        let defenders = n > 0 ? defAerial / n : 0.65
        let xg = min(0.45, max(0.02, 0.07 * delivery * aerial / max(0.4, defenders) * exp(gaussian() * 0.6)))
        attSide.shots += 1
        attSide.xG += xg
        let keeperFactor = min(1.25, max(0.75, 1.0 - (keeper - 65.0) * 0.008))
        if Double.random(in: 0..<1) < xg * keeperFactor {
            attSide.goals += 1
            attSide.shotsOnTarget += 1
            attSide.active[headerIdx].goals += 1
            attSide.active[headerIdx].currentRating += 1.0
            attSide.active[takerIdx].assists += 1
            attSide.active[takerIdx].currentRating += 0.6
            concede(&defSide, keeperIdx: keeperIndex(defSide))
            let text = Commentary.goal(scorer: target, assister: taker, club: attackingClub, opponent: defendingClub, minute: minute,
                                       homeGoals: attackerIsHome ? attSide.goals : defSide.goals,
                                       awayGoals: attackerIsHome ? defSide.goals : attSide.goals,
                                       isHome: attackerIsHome, goalType: .glancingCornerHeader)
            state.events.append(MatchEvent(minute: minute, type: .goal, clubId: attackingClub.id, playerId: target.id,
                                           assistPlayerId: taker.id, shortText: text.short, detailText: text.detail, isHomeTeam: attackerIsHome))
        } else if Double.random(in: 0..<1) < 0.3 {
            attSide.shotsOnTarget += 1
            defSide.saves += 1
            if let g = keeperIndex(defSide) { defSide.active[g].currentRating += 0.15 }
        }
    }

    private static func directFreeKick(attackerIsHome: Bool, state: inout PausedMatch, homeClub: Club, awayClub: Club, minute: Int, keeper: Double) {
        let attackingClub = attackerIsHome ? homeClub : awayClub
        let defendingClub = attackerIsHome ? awayClub : homeClub
        var attSide = attackerIsHome ? state.home : state.away
        var defSide = attackerIsHome ? state.away : state.home
        defer {
            if attackerIsHome { state.home = attSide; state.away = defSide } else { state.away = attSide; state.home = defSide }
        }
        let onPitch = attSide.active.indices.filter { attSide.active[$0].isOnPitch && attSide.active[$0].slot != .GK }
        guard let takerIdx = onPitch.first(where: { attSide.active[$0].player.id == attackingClub.tactics.freeKickTaker })
                ?? onPitch.max(by: { attSide.active[$0].player.attributes.freeKicks < attSide.active[$1].player.attributes.freeKicks }) else { return }
        let taker = attSide.active[takerIdx].player
        // Direct free kicks go in about one time in fourteen; the very best
        // takers manage one in eight.
        let xg = min(0.13, max(0.03, 0.075 * Double(taker.attributes.freeKicks) / 70.0))
        attSide.shots += 1
        attSide.xG += xg
        let keeperFactor = min(1.25, max(0.75, 1.0 - (keeper - 65.0) * 0.008))
        if Double.random(in: 0..<1) < xg * keeperFactor {
            attSide.goals += 1
            attSide.shotsOnTarget += 1
            attSide.active[takerIdx].goals += 1
            attSide.active[takerIdx].currentRating += 1.2
            concede(&defSide, keeperIdx: keeperIndex(defSide))
            let text = Commentary.goal(scorer: taker, assister: nil, club: attackingClub, opponent: defendingClub, minute: minute,
                                       homeGoals: attackerIsHome ? attSide.goals : defSide.goals,
                                       awayGoals: attackerIsHome ? defSide.goals : attSide.goals,
                                       isHome: attackerIsHome, goalType: .curlingFreeKick)
            state.events.append(MatchEvent(minute: minute, type: .goal, clubId: attackingClub.id, playerId: taker.id,
                                           shortText: text.short, detailText: text.detail, isHomeTeam: attackerIsHome))
        } else if Double.random(in: 0..<1) < 0.33 {
            attSide.shotsOnTarget += 1
            defSide.saves += 1
            if let g = keeperIndex(defSide) { defSide.active[g].currentRating += 0.15 }
            let text = Commentary.freeKickSaved(taker: taker, club: attackingClub, minute: minute)
            state.events.append(MatchEvent(minute: minute, type: .freeKick, clubId: attackingClub.id, playerId: taker.id,
                                           shortText: text.short, detailText: text.detail, isHomeTeam: attackerIsHome))
        }
    }

    // MARK: Fouls, Cards & Penalties

    private static func foul(defendingIsHome: Bool, state: inout PausedMatch, homeClub: Club, awayClub: Club, minute: Int,
                             keeper: Double, config: SimulationConfig) {
        let foulingClub = defendingIsHome ? homeClub : awayClub
        var side = defendingIsHome ? state.home : state.away
        side.fouls += 1
        // Who commits it: defenders and holding midfielders, the aggressive more so.
        let candidates = side.active.indices.filter { side.active[$0].isOnPitch }
        guard !candidates.isEmpty else { return }
        func weight(_ p: ActiveMatchPlayer) -> Double {
            let positionWeight: Double
            switch p.slot.category {
            case .defender: positionWeight = 1.3
            case .midfielder: positionWeight = p.slot == .CDM ? 1.6 : 1.0
            case .forward: positionWeight = 0.7
            case .goalkeeper: positionWeight = 0.05
            }
            let booked = p.yellowCards > 0 ? 0.6 : 1.0
            return positionWeight * booked * (0.6 + Double(p.player.attributes.aggression) / 100.0)
        }
        let weights = candidates.map { weight(side.active[$0]) }
        var roll = Double.random(in: 0..<max(0.001, weights.reduce(0, +)))
        var foulerIdx = candidates[0]
        for (i, w) in zip(candidates, weights) {
            roll -= w
            if roll < 0 { foulerIdx = i; break }
        }
        let fouler = side.active[foulerIdx]
        side.active[foulerIdx].currentRating -= 0.05

        // The man fouled: an outfield player of the other side.
        let otherSide = defendingIsHome ? state.away : state.home
        let victimIdx = otherSide.active.indices
            .filter { otherSide.active[$0].isOnPitch && otherSide.active[$0].slot != .GK }
            .randomElement()
        let victim = victimIdx.map { otherSide.active[$0].player }

        // Some fouls hurt the man fouled.
        if Double.random(in: 0..<1) < 0.005 + Double(config.derbyIntensity) * 0.002 {
            var victimSide = defendingIsHome ? state.away : state.home
            if let v = victimIdx, v < victimSide.active.count, victimSide.active[v].isOnPitch {
                injure(&victimSide, index: v, club: defendingIsHome ? awayClub : homeClub, isHome: !defendingIsHome,
                       minute: minute, contact: true, events: &state.events)
                if defendingIsHome { state.away = victimSide } else { state.home = victimSide }
            }
        }

        // Where it happened.
        let roll2 = Double.random(in: 0..<1)
        let isPenalty = roll2 < Tuning.penaltyPerFoul
        let isDangerousFreeKick = !isPenalty && roll2 < Tuning.penaltyPerFoul + Tuning.directFreeKickPerFoul

        // The referee's decision.
        let aggression = Double(fouler.player.attributes.aggression)
        let tackling = Double(fouler.player.attributes.tackling)
        var cardChance = Tuning.cardPerFoul * (0.55 + aggression / 110.0) * (1.25 - tackling / 200.0)
        if fouler.yellowCards > 0 { cardChance *= 0.55 }   // a booked man is careful
        cardChance *= fouler.player.personality.cardFactor   // hotheads see more cards
        if isPenalty { cardChance += 0.25 }
        cardChance += Double(config.derbyIntensity) * 0.03
        let straightRed = Double.random(in: 0..<1) < Tuning.straightRedPerFoul * (isPenalty ? 4 : 1) * (0.6 + aggression / 100.0)

        if straightRed {
            sendOff(&side, index: foulerIdx, club: foulingClub, isHome: defendingIsHome, minute: minute, secondYellow: false,
                    ban: isPenalty ? 1 : (Double.random(in: 0..<1) < 0.6 ? 3 : 1), victim: victim, events: &state.events)
        } else if Double.random(in: 0..<1) < cardChance {
            book(&side, index: foulerIdx, club: foulingClub, isHome: defendingIsHome, minute: minute, victim: victim, events: &state.events)
        } else if !isPenalty && Double.random(in: 0..<1) < 0.5 {
            // An ordinary foul: a line of commentary, not every time.
            let text = Commentary.foul(player: fouler.player, victim: victim, club: foulingClub, minute: minute)
            state.events.append(MatchEvent(minute: minute, type: .commentary, clubId: foulingClub.id, playerId: fouler.player.id,
                                           shortText: text.short, detailText: text.detail, isHomeTeam: defendingIsHome))
        }
        if defendingIsHome { state.home = side } else { state.away = side }

        if isPenalty {
            // VAR looks at most penalties: some are overturned, some confirmed.
            let roll = Double.random(in: 0..<1)
            let kickers = defendingIsHome ? awayClub : homeClub
            if roll < 0.15 {
                state.events.append(MatchEvent(minute: minute, type: .varDecision, clubId: kickers.id, playerId: victim?.id,
                                               shortText: "VAR: penalty overturned \(minute)'",
                                               detailText: CommentaryLines.varPenaltyOverturned(victim: victim, club: foulingClub).randomElement()!,
                                               isHomeTeam: !defendingIsHome))
            } else {
                if roll < 0.4 {
                    state.events.append(MatchEvent(minute: minute, type: .varDecision, clubId: kickers.id, playerId: victim?.id,
                                                   shortText: "VAR: penalty confirmed \(minute)'",
                                                   detailText: CommentaryLines.varPenaltyConfirmed(victim: victim).randomElement()!,
                                                   isHomeTeam: !defendingIsHome))
                }
                penalty(kickerIsHome: !defendingIsHome, state: &state, homeClub: homeClub, awayClub: awayClub, minute: minute)
            }
        } else if isDangerousFreeKick {
            directFreeKick(attackerIsHome: !defendingIsHome, state: &state, homeClub: homeClub, awayClub: awayClub, minute: minute, keeper: keeper)
        }
    }

    private static func book(_ side: inout SideState, index: Int, club: Club, isHome: Bool, minute: Int, victim: Player? = nil,
                             events: inout [MatchEvent]) {
        let player = side.active[index].player
        if side.active[index].yellowCards >= 1 {
            side.active[index].yellowCards += 1
            sendOff(&side, index: index, club: club, isHome: isHome, minute: minute, secondYellow: true, ban: 1, victim: victim,
                    events: &events)
            return
        }
        side.active[index].yellowCards = 1
        side.active[index].currentRating -= 0.3
        let text = Commentary.card(player: player, club: club, isRed: false, minute: minute, victim: victim)
        events.append(MatchEvent(minute: minute, type: .yellowCard, clubId: club.id, playerId: player.id,
                                 shortText: text.short, detailText: text.detail, isHomeTeam: isHome))
    }

    private static func sendOff(_ side: inout SideState, index: Int, club: Club, isHome: Bool, minute: Int, secondYellow: Bool,
                                ban: Int, victim: Player? = nil, events: inout [MatchEvent]) {
        let player = side.active[index].player
        side.active[index].isSentOff = true
        side.active[index].redCardBan = ban
        side.active[index].currentRating -= secondYellow ? 1.2 : 1.5
        let text = Commentary.card(player: player, club: club, isRed: !secondYellow, isSecondYellow: secondYellow, minute: minute,
                                   victim: victim)
        events.append(MatchEvent(minute: minute, type: secondYellow ? .secondYellow : .redCard, clubId: club.id, playerId: player.id,
                                 shortText: text.short, detailText: text.detail, isHomeTeam: isHome))
        if !secondYellow && Double.random(in: 0..<1) < 0.35 {
            events.append(MatchEvent(minute: minute, type: .varDecision, clubId: club.id, playerId: player.id,
                                     shortText: "VAR: red card confirmed \(minute)'",
                                     detailText: CommentaryLines.varRedConfirmed(player: player).randomElement()!,
                                     isHomeTeam: isHome))
        }
    }

    private static func bookForTimeWasting(_ side: inout SideState, club: Club, isHome: Bool, minute: Int, events: inout [MatchEvent]) {
        let candidates = side.active.indices.filter { side.active[$0].isOnPitch && side.active[$0].yellowCards == 0 }
        guard let idx = candidates.first(where: { side.active[$0].slot == .GK }) ?? candidates.randomElement() else { return }
        let player = side.active[idx].player
        side.active[idx].yellowCards = 1
        side.active[idx].currentRating -= 0.2
        let text = Commentary.timeWastingBooking(player: player, club: club, minute: minute)
        events.append(MatchEvent(minute: minute, type: .yellowCard, clubId: club.id, playerId: player.id,
                                 shortText: text.short, detailText: text.detail, isHomeTeam: isHome))
    }

    private static func penalty(kickerIsHome: Bool, state: inout PausedMatch, homeClub: Club, awayClub: Club, minute: Int) {
        let kickingClub = kickerIsHome ? homeClub : awayClub
        let defendingClub = kickerIsHome ? awayClub : homeClub
        var attSide = kickerIsHome ? state.home : state.away
        var defSide = kickerIsHome ? state.away : state.home
        defer {
            if kickerIsHome { state.home = attSide; state.away = defSide } else { state.away = attSide; state.home = defSide }
        }
        let onPitch = attSide.active.indices.filter { attSide.active[$0].isOnPitch && attSide.active[$0].slot != .GK }
        guard let takerIdx = onPitch.first(where: { attSide.active[$0].player.id == kickingClub.tactics.penaltyTaker })
                ?? onPitch.max(by: { attSide.active[$0].player.attributes.penalties < attSide.active[$1].player.attributes.penalties }),
              let gkIdx = keeperIndex(defSide) else { return }
        let taker = attSide.active[takerIdx].player
        let gk = defSide.active[gkIdx].player
        attSide.shots += 1
        attSide.xG += 0.76
        let skill = Double(taker.attributes.penalties + taker.attributes.composure)
        let keeping = Double(gk.attributes.oneOnOnes + gk.attributes.reflexes) * (1 + gk.keeperReach)
        let conversion = min(0.90, max(0.60, 0.76 + (skill - keeping) * 0.0015))
        if Double.random(in: 0..<1) < conversion {
            attSide.goals += 1
            attSide.shotsOnTarget += 1
            attSide.active[takerIdx].goals += 1
            attSide.active[takerIdx].currentRating += 0.8
            concede(&defSide, keeperIdx: gkIdx)
            let text = Commentary.goal(scorer: taker, assister: nil, club: kickingClub, opponent: defendingClub, minute: minute,
                                       homeGoals: kickerIsHome ? attSide.goals : defSide.goals,
                                       awayGoals: kickerIsHome ? defSide.goals : attSide.goals,
                                       isHome: kickerIsHome, goalType: .clinicalPenalty)
            state.events.append(MatchEvent(minute: minute, type: .goal, clubId: kickingClub.id, playerId: taker.id,
                                           shortText: text.short, detailText: text.detail, isHomeTeam: kickerIsHome))
        } else {
            let saved = Double.random(in: 0..<1) < 0.7
            attSide.active[takerIdx].currentRating -= 0.8
            if saved {
                attSide.shotsOnTarget += 1
                defSide.saves += 1
                defSide.active[gkIdx].currentRating += 0.9
            }
            let shortText = saved ? "PENALTY SAVED! \(gk.displayName) denies \(taker.displayName)! \(minute)'"
                                  : "PENALTY MISSED! \(taker.displayName) puts it wide! \(minute)'"
            let detail = saved
                ? CommentaryLines.penaltySaved(taker: taker, keeper: gk).randomElement()!
                : CommentaryLines.penaltyMissed(taker: taker, club: kickingClub).randomElement()! + " A huge let-off for \(defendingClub.name)."
            state.events.append(MatchEvent(minute: minute, type: .penaltyMissed, clubId: kickingClub.id, playerId: taker.id,
                                           shortText: shortText, detailText: detail, isHomeTeam: kickerIsHome))
        }
    }

    // MARK: - Penalty Shootout

    /// Returns the shootout score (home, away).
    private static func resolvePenaltyShootout(homeClub: Club, awayClub: Club, state: inout PausedMatch) -> (Int, Int) {
        state.events.append(MatchEvent(minute: state.maxMinute, type: .penaltyShootout, shortText: "PENALTY SHOOTOUT BEGINS!",
                                       detailText: "All square after extra time! The tie will be decided from twelve yards.", isHomeTeam: true))
        func takers(_ side: SideState) -> [Player] {
            let on = side.active.filter { $0.isOnPitch }.map { $0.player }
            // The keeper goes last; the best penalty takers first.
            return on.sorted { a, b in
                if (a.primaryPosition == .GK) != (b.primaryPosition == .GK) { return b.primaryPosition == .GK }
                return a.attributes.penalties + a.attributes.composure > b.attributes.penalties + b.attributes.composure
            }
        }
        let homeTakers = takers(state.home)
        let awayTakers = takers(state.away)
        guard !homeTakers.isEmpty, !awayTakers.isEmpty else { return Bool.random() ? (1, 0) : (0, 1) }
        let homeGk = keeperIndex(state.home).map { state.home.active[$0].player }
        let awayGk = keeperIndex(state.away).map { state.away.active[$0].player }
        func chance(_ taker: Player, _ keeper: Player?) -> Double {
            let k = keeper.map { Double($0.attributes.reflexes + $0.attributes.oneOnOnes) * (1 + $0.keeperReach) } ?? 100
            return min(0.92, max(0.55, 0.75 + (Double(taker.attributes.penalties + taker.attributes.composure) - k) * 0.0015))
        }
        var h = 0, a = 0
        var round = 1
        // One kick, with its line of commentary and the running score.
        func kick(_ taker: Player, keeper: Player?, isHome: Bool) -> Bool {
            let club = isHome ? homeClub : awayClub
            let scored = Double.random(in: 0..<1) < chance(taker, keeper)
            let saved = !scored && keeper != nil && Double.random(in: 0..<1) < 0.7
            if scored { if isHome { h += 1 } else { a += 1 } }
            let line: String
            if scored {
                line = CommentaryLines.shootoutScored(taker: taker, keeper: keeper?.fullName ?? "the keeper").randomElement()!
            } else if saved, let keeper {
                line = CommentaryLines.shootoutSaved(taker: taker, keeper: keeper).randomElement()!
            } else {
                line = CommentaryLines.shootoutMissed(taker: taker).randomElement()!
            }
            let tally = "\(homeClub.shortName) \(h)-\(a) \(awayClub.shortName)"
            state.events.append(MatchEvent(minute: state.maxMinute, type: .penaltyShootout, clubId: club.id, playerId: taker.id,
                                           shortText: "\(scored ? "Scored" : saved ? "Saved" : "Missed"): \(taker.displayName) (\(tally))",
                                           detailText: "\(line) Shootout: \(tally).",
                                           isHomeTeam: isHome))
            return scored
        }
        while round <= 30 {
            _ = kick(homeTakers[(round - 1) % homeTakers.count], keeper: awayGk, isHome: true)
            // Over as soon as either side can't be caught.
            if round <= 5 && (h > a + (6 - round) || a > h + (5 - round)) { break }
            _ = kick(awayTakers[(round - 1) % awayTakers.count], keeper: homeGk, isHome: false)
            if round >= 5 {
                if h != a { break }
            } else if abs(h - a) > 5 - round {
                break
            }
            if round == 5 {
                state.events.append(MatchEvent(minute: state.maxMinute, type: .penaltyShootout,
                                               shortText: "Sudden death! \(h)-\(a)",
                                               detailText: CommentaryLines.shootoutSuddenDeath(home: homeClub, away: awayClub, score: "\(h)-\(a)").randomElement()!,
                                               isHomeTeam: true))
            }
            round += 1
        }
        if h == a { if Bool.random() { h += 1 } else { a += 1 } }
        let homeWin = h > a
        let winner = homeWin ? homeClub : awayClub
        state.events.append(MatchEvent(minute: state.maxMinute, type: .penaltyShootout,
                                       shortText: "\(winner.name) win on penalties (\(max(h, a))-\(min(h, a)))!",
                                       detailText: homeWin ? "Jubilation for \(homeClub.name) as they prevail in the shootout!"
                                                           : "Heroics from the spot! \(awayClub.name) go through!",
                                       isHomeTeam: homeWin))
        return (h, a)
    }

    // MARK: - Fatigue

    private static func updateFatigue(_ side: inout SideState, tactics: Tactics, weather: MatchWeather = .clear) {
        let drain = fatigueDrain(tactics, weather: weather)
        for idx in side.active.indices where side.active[idx].isOnPitch {
            side.active[idx].minutesPlayed += 1
            side.active[idx].currentFatigue = min(100.0, side.active[idx].currentFatigue + fatiguePerMinute(side.active[idx], drain: drain))
        }
    }

    private static func fatigueDrain(_ tactics: Tactics, weather: MatchWeather = .clear) -> Double {
        var drain = tactics.pressing.staminaDrainMultiplier * weather.fatigueFactor
        switch tactics.tempo { case .fast: drain *= 1.08; case .normal: break; case .slow: drain *= 0.94 }
        return drain
    }

    private static func fatiguePerMinute(_ p: ActiveMatchPlayer, drain: Double) -> Double {
        let stamina = Double(p.player.attributes.stamina)
        // A keeper barely tires.
        let positionDrain = p.slot == .GK ? 0.3 : 1.0
        // Arriving short of match fitness, a player tires sooner.
        let fitnessDrain = 1.0 + max(0, 85 - p.player.matchFitness) / 100.0
        return max(0.08, 0.56 - stamina * 0.0031) * drain * positionDrain * fitnessDrain
            * p.fatigueFactor
    }

    // MARK: - Injuries

    /// Each player on the pitch, each minute: fitness, tiredness, age and his
    /// own body (some players break down more than others) set the risk.
    private static func checkInjuries(_ side: inout SideState, club: Club, isHome: Bool, minute: Int, config: SimulationConfig,
                                      events: inout [MatchEvent]) {
        for idx in side.active.indices where side.active[idx].isOnPitch && !side.active[idx].mustComeOff {
            let base: Double
            if let known = side.active[idx].injuryProneness {
                base = known
            } else {
                base = InjuryEngine.baseMatchRisk(player: side.active[idx].player,
                                                  proneness: InjuryEngine.proneness(of: side.active[idx].player))
                side.active[idx].injuryProneness = base
            }
            let risk = InjuryEngine.matchInjuryRisk(base: base,
                                                    fatigue: side.active[idx].currentFatigue,
                                                    minute: minute,
                                                    pressing: club.tactics.pressing,
                                                    carryingKnock: side.active[idx].carryingKnock)
            if Double.random(in: 0..<1) < Tuning.injuryHazard * risk {
                injure(&side, index: idx, club: club, isHome: isHome, minute: minute, contact: false, events: &events)
            }
        }
    }

    private static func injure(_ side: inout SideState, index: Int, club: Club, isHome: Bool, minute: Int, contact: Bool,
                               events: inout [MatchEvent]) {
        let outcome = InjuryEngine.matchInjury(player: side.active[index].player, contact: contact)
        let player = side.active[index].player
        switch outcome {
        case .knock:
            // Treated on the pitch and carries on, a bit slower.
            if side.active[index].carryingKnock { return }
            side.active[index].carryingKnock = true
            side.active[index].currentFatigue = min(100, side.active[index].currentFatigue + 8)
            let text = Commentary.knock(player: player, club: club, minute: minute)
            events.append(MatchEvent(minute: minute, type: .commentary, clubId: club.id, playerId: player.id,
                                     shortText: text.short, detailText: text.detail, isHomeTeam: isHome))
        case .playsOn(let injury):
            // Hurt, but tries to run it off. He is worse for it and can be taken off.
            side.active[index].player.injury = injury
            side.active[index].carryingKnock = true
            let text = Commentary.playingThroughInjury(player: player, club: club, minute: minute)
            events.append(MatchEvent(minute: minute, type: .injury, clubId: club.id, playerId: player.id,
                                     shortText: text.short, detailText: text.detail, isHomeTeam: isHome))
        case .forcedOff(let injury):
            side.active[index].player.injury = injury
            side.active[index].mustComeOff = true
            let text = Commentary.injury(player: player, club: club, minute: minute, injuryType: injury.type)
            events.append(MatchEvent(minute: minute, type: .injury, clubId: club.id, playerId: player.id,
                                     shortText: text.short, detailText: text.detail, isHomeTeam: isHome))
        }
    }

    /// Players who cannot carry on are replaced, unless they belong to the
    /// manager and a live match will stop for him to choose (he gets one
    /// minute's stop; if he does nothing, the physio's call stands).
    private static func handleForcedChanges(_ state: inout PausedMatch, homeClub: Club, awayClub: Club, minute: Int, config: SimulationConfig) {
        for isHome in [true, false] {
            var side = isHome ? state.home : state.away
            let club = isHome ? homeClub : awayClub
            let isUser = club.id == config.userClubId
            for idx in side.active.indices where side.active[idx].isOnPitch && side.active[idx].mustComeOff {
                if isUser && config.pauseForUserDecisions && !side.active[idx].managerTold { continue }
                if side.canSubstitute(atMinute: minute, extraTime: state.isExtraTime),
                   let benchIdx = bestReplacement(for: side.active[idx].slot, bench: side.bench) {
                    let incoming = side.bench[benchIdx]
                    substitute(&side, outIndex: idx, incoming: incoming, club: club, isHome: isHome, minute: minute,
                               reason: .injury, events: &state.events)
                } else {
                    // No changes left: down to ten.
                    side.active[idx].leftInjured = true
                    let player = side.active[idx].player
                    state.events.append(MatchEvent(
                        minute: minute, type: .commentary, clubId: club.id, playerId: player.id,
                        shortText: "\(club.name) down to \(side.onPitchCount) men",
                        detailText: "\(player.fullName) cannot continue and \(club.name) have no changes left. They will have to see it out a man light.",
                        isHomeTeam: isHome))
                    // An outfield player takes the gloves if the keeper went off.
                    if side.active[idx].slot == .GK,
                       let stand = side.active.indices.filter({ side.active[$0].isOnPitch }).max(by: {
                           side.active[$0].player.attributes.calculateOverall(for: .GK) < side.active[$1].player.attributes.calculateOverall(for: .GK)
                       }) {
                        let oldSlot = side.active[stand].slot
                        side.active[stand].slot = .GK
                        side.active[stand].slotRating = rating(of: side.active[stand].player, in: .GK)
                        side.active[idx].slot = oldSlot
                    }
                }
            }
            // A keeper sent off: the reserve keeper comes on for an outfield
            // player, as any manager would do. Nobody used to take the gloves:
            // the side played on with the engine's lowest keeper rating and
            // the keeper on the bench never came on. The manager's own
            // side is his to change: his lineup is re-applied every minute of
            // a live match, so the engine must not rearrange it.
            let keeperOnPitch = side.active.contains { $0.isOnPitch && $0.slot == .GK }
            let keeperSentOff = side.active.contains { $0.isSentOff && $0.slot == .GK }
            if keeperSentOff, !keeperOnPitch, !isUser,
               side.canSubstitute(atMinute: minute, extraTime: state.isExtraTime),
               let gkIdx = side.bench.firstIndex(where: { $0.primaryPosition == .GK }),
               let outIdx = side.active.indices
                   .filter({ side.active[$0].isOnPitch })
                   .min(by: { side.active[$0].effectiveSkill() < side.active[$1].effectiveSkill() }) {
                let keeper = side.bench[gkIdx]
                substitute(&side, outIndex: outIdx, incoming: keeper, club: club, isHome: isHome, minute: minute,
                           reason: .tactical, events: &state.events)
                side.active[outIdx].slot = .GK
                side.active[outIdx].slotRating = rating(of: keeper, in: .GK)
            }
            if isHome { state.home = side } else { state.away = side }
        }
    }

    /// The bench player best suited to a position.
    private static func bestReplacement(for slot: Position, bench: [Player]) -> Int? {
        guard !bench.isEmpty else { return nil }
        let candidates = bench.indices.filter { slot == .GK ? bench[$0].primaryPosition == .GK : bench[$0].primaryPosition != .GK }
        let pool = candidates.isEmpty ? Array(bench.indices) : candidates
        return pool.max { rating(of: bench[$0], in: slot) < rating(of: bench[$1], in: slot) }
    }

    // MARK: - AI Substitutions

    /// How a computer manager (or the user's assistant, when allowed) uses
    /// the bench: tired legs, a booked defender on the edge, a player having a
    /// shocker, and the game state: an extra forward when chasing it, an extra
    /// defender to see out a lead. Changes come in two or three windows, as
    /// real managers make them.
    private static func aiSubstitutions(
        _ side: inout SideState,
        opponentGoals: Int,
        club: Club,
        isHome: Bool,
        minute: Int,
        extraTime: Bool,
        aggression: MatchSettings.AutoSubAggression,
        events: inout [MatchEvent]
    ) {
        guard minute >= 46, !side.bench.isEmpty, side.canSubstitute(atMinute: minute, extraTime: extraTime) else { return }
        // Decision points: rarely at the break, mostly from the hour.
        let decideNow: Bool
        if minute == 46 { decideNow = Double.random(in: 0..<1) < (side.goals < opponentGoals ? 0.35 : 0.12) }
        else if minute < 55 { decideNow = Double.random(in: 0..<1) < 0.02 }
        else if minute <= 88 { decideNow = Double.random(in: 0..<1) < 0.10 }
        // Extra time brings an extra change and window; without this branch
        // no side the engine runs could ever use them.
        else if extraTime { decideNow = Double.random(in: 0..<1) < 0.06 }
        else { decideNow = false }
        guard decideNow else { return }

        let goalDiff = side.goals - opponentGoals
        let threshold = aggression.fatigueThreshold
        var changesThisWindow = 0
        let maxThisWindow = minute >= 75 ? 3 : 2
        let subsCap = min(aggression.maxSubs + (extraTime ? 1 : 0), Tuning.maxSubs + (extraTime ? 1 : 0))

        while changesThisWindow < maxThisWindow, side.subsUsed < subsCap,
              side.canSubstitute(atMinute: minute, extraTime: extraTime), !side.bench.isEmpty {
            // Who should come off, and why.
            var best: (idx: Int, score: Double, reason: SubReason)? = nil
            for idx in side.active.indices where side.active[idx].isOnPitch && side.active[idx].slot != .GK {
                let p = side.active[idx]
                var score = (p.currentFatigue - threshold) / 10.0
                var reason: SubReason = .fatigue
                if p.carryingKnock { score += 1.2 }
                if p.yellowCards > 0 && p.slot.category != .forward && minute >= 55 {
                    score += 0.7
                    if score > 0.6 { reason = .booked }
                }
                if p.currentRating < 5.8 && minute >= 55 {
                    score += 0.6 + (5.8 - p.currentRating)
                    reason = .poorForm
                }
                if goalDiff < 0 && minute >= 60 && (p.slot.category == .defender || p.slot == .CDM) {
                    score += 0.9
                    reason = .chasing
                }
                if goalDiff > 0 && minute >= 72 && p.slot.category == .forward {
                    score += 0.8
                    reason = .protecting
                }
                score += max(0, Double(minute - 55) / 30.0)   // fresh legs as the game wears on
                if score > (best?.score ?? 0.9) { best = (idx, score, reason) }
            }
            guard let choice = best else { break }
            // Who comes on.
            let outSlot = side.active[choice.idx].slot
            let benchIdx: Int?
            switch choice.reason {
            case .chasing:
                benchIdx = side.bench.indices.filter { side.bench[$0].primaryPosition.isAttacking }
                    .max { side.bench[$0].overall < side.bench[$1].overall } ?? bestReplacement(for: outSlot, bench: side.bench)
            case .protecting:
                benchIdx = side.bench.indices.filter { side.bench[$0].primaryPosition.category == .defender || side.bench[$0].primaryPosition == .CDM }
                    .max { side.bench[$0].overall < side.bench[$1].overall } ?? bestReplacement(for: outSlot, bench: side.bench)
            default:
                benchIdx = bestReplacement(for: outSlot, bench: side.bench)
            }
            guard let b = benchIdx else { break }
            let incoming = side.bench[b]
            // Not worth it if the replacement is much worse, unless he is spent.
            let current = side.active[choice.idx].effectiveSkill()
            let replacement = rating(of: incoming, in: outSlot)
            if replacement < current * 0.85 && choice.reason != .chasing && choice.reason != .protecting && choice.score < 2.5 { break }
            substitute(&side, outIndex: choice.idx, incoming: incoming, club: club, isHome: isHome,
                       minute: minute, reason: choice.reason, events: &events)
            // A tactical change reshapes the side: the newcomer plays his own
            // position (an extra striker, an extra centre-back).
            if choice.reason == .chasing || choice.reason == .protecting {
                side.active[choice.idx].slot = incoming.primaryPosition
                side.active[choice.idx].slotRating = Double(incoming.overall)
            }
            changesThisWindow += 1
        }
    }

    // MARK: - Ratings

    private static func finaliseRatings(_ side: inout SideState, goalsFor: Int, goalsAgainst: Int) {
        let resultBonus = goalsFor > goalsAgainst ? 0.25 : (goalsFor < goalsAgainst ? -0.25 : 0)
        func adjust(_ p: inout ActiveMatchPlayer) {
            guard p.minutesPlayed > 0 else { return }
            var r = p.currentRating + resultBonus + gaussian() * 0.3
            if goalsAgainst == 0 && p.minutesPlayed >= 60 {
                if p.slot == .GK { r += 0.6 } else if p.slot.category == .defender { r += 0.4 }
            }
            // A short cameo stays close to average.
            if p.minutesPlayed < 20 { r = 6.0 + (r - 6.0) * 0.5 }
            p.currentRating = min(10.0, max(3.0, r))
        }
        for i in side.active.indices { adjust(&side.active[i]) }
        for i in side.departed.indices { adjust(&side.departed[i]) }
    }

    // MARK: - Post-Match Club State Synchronization

    private static func applyMatchToClub(club: inout Club, players: [ActiveMatchPlayer], opponentGoals: Int, motmId: UUID?) {
        for ap in players {
            guard var p = club.player(withId: ap.player.id) else { continue }
            p.recordMatch(
                rating: (min(10, max(3, ap.currentRating)) * 10).rounded() / 10,
                minutes: ap.minutesPlayed,
                goals: ap.goals,
                assists: ap.assists,
                yellowCard: ap.yellowCards == 1 && !ap.isSentOff,
                redCard: ap.isSentOff,
                cleanSheet: opponentGoals == 0 && ap.minutesPlayed >= 60,
                // A keeper is charged with the goals let in while he played
                // (all of them over a full match; a share for a part).
                goalsConceded: ap.slot == .GK
                    ? Int((Double(opponentGoals) * min(1.0, Double(ap.minutesPlayed) / 90.0)).rounded())
                    : 0,
                isMotm: p.id == motmId,
                redCardBan: ap.redCardBan,
                matchFatigue: ap.currentFatigue
            )
            if let inj = ap.player.injury {
                p.injury = inj
            }
            club.updatePlayer(p)
        }
    }
}

// MARK: - Quick simulation

extension MatchEngine {
    /// A whole match in one step, for fixtures the manager is not following
    /// (other countries' leagues and cups). The expected goals come from the
    /// engine's own model of the two elevens (strength, tactics, fit, legs
    /// tiring, home advantage); goals then arrive through the ninety minutes
    /// with the same easing-off when a side is well ahead. Scorers, assists,
    /// cards, injuries, substitutions, fatigue and ratings are dealt out as
    /// the full engine deals them, so tables, scoring charts and awards look
    /// the same, at a fraction of the cost (the full engine plays every
    /// minute of every match).
    public static func simulateQuickMatch(home homeClub: inout Club, away awayClub: inout Club,
                                          config: SimulationConfig) -> MatchResult {
        homeClub.ensureTacticalIntegrity()
        awayClub.ensureTacticalIntegrity()
        var home = SideState(club: homeClub)
        var away = SideState(club: awayClub)

        // Expected goals: the engine's threat model at three moments, with
        // legs tiring between them (as in `styleOutlook`).
        let homeRates = home.active.map { fatiguePerMinute($0, drain: fatigueDrain(homeClub.tactics, weather: config.weather)) }
        let awayRates = away.active.map { fatiguePerMinute($0, drain: fatigueDrain(awayClub.tactics, weather: config.weather)) }
        var homeThreat = 0.0, awayThreat = 0.0, homeShare = 0.0
        var middle: (home: Setup, away: Setup)?
        let checkpoints = [10, 45, 78]
        for minute in checkpoints {
            var h = home, a = away
            for i in h.active.indices { h.active[i].currentFatigue = min(100, homeRates[i] * Double(minute - 1)) }
            for i in a.active.indices { a.active[i].currentFatigue = min(100, awayRates[i] * Double(minute - 1)) }
            let hs = setup(h, club: homeClub, isHome: true, config: config, minute: minute, goalDiff: 0, isUserSide: true)
            let aw = setup(a, club: awayClub, isHome: false, config: config, minute: minute, goalDiff: 0, isUserSide: true)
            let share = possessionShare(hs, aw)
            homeShare += share
            homeThreat += projectedThreat(hs, against: aw, possession: share)
            awayThreat += projectedThreat(aw, against: hs, possession: 1 - share)
            if minute == 45 { middle = (hs, aw) }
        }
        let count = Double(checkpoints.count)
        homeThreat /= count; awayThreat /= count; homeShare /= count
        // Finishing: the threat model counts chances, the full engine also
        // asks whether the players taking them can finish (as every shot
        // does there: shooting and composure against a 65 average).
        func finishing(_ side: SideState) -> Double {
            var weighted = 0.0, total = 0.0
            for p in side.active where p.slot != .GK {
                let w = shooterWeight(p)
                let f = Double(p.player.attributes.shooting) * 0.6 + Double(p.player.attributes.composure) * 0.4
                weighted += w * min(1.3, max(0.7, 1.0 + (f - 65.0) * 0.01)); total += w
            }
            return total > 0 ? weighted / total : 1
        }
        let shotFactor = config.weather.shotFactor
        let homeRate = (homeThreat * 90 * Tuning.quickOpenPlayScale * shotFactor * finishing(home) + Tuning.quickSetPieceGoals) / 90
        let awayRate = (awayThreat * 90 * Tuning.quickOpenPlayScale * shotFactor * finishing(away) + Tuning.quickSetPieceGoals) / 90

        // Substitutions: three to five changes from the hour, tired legs first.
        let stoppage = Int.random(in: 2...6)
        let fullTime = 90 + stoppage
        func plan(_ side: SideState, rates: [Double]) -> [(out: Int, minute: Int, player: Player)] {
            var bench = side.bench.filter { $0.injury == nil && $0.suspendedMatches == 0 }
            let changes = min(bench.count, Int.random(in: 3...5))
            var outfield = side.active.indices.filter { side.active[$0].slot != .GK }
            outfield.sort { rates[$0] * Double.random(in: 0.7...1.3) > rates[$1] * Double.random(in: 0.7...1.3) }
            var subs: [(out: Int, minute: Int, player: Player)] = []
            for k in 0..<changes where k < outfield.count {
                let idx = outfield[k]
                let category = side.active[idx].slot.category
                let pick = bench.firstIndex { $0.primaryPosition.category == category && $0.primaryPosition != .GK }
                    ?? bench.firstIndex { $0.primaryPosition != .GK }
                guard let b = pick else { break }
                subs.append((idx, Int.random(in: 55...86), bench.remove(at: b)))
            }
            return subs.sorted { $0.minute < $1.minute }
        }
        let homeSubs = plan(home, rates: homeRates)
        let awaySubs = plan(away, rates: awayRates)
        // Red cards change the game: the side down to ten makes less and
        // concedes more from then on.
        func redCardMinute() -> Int? {
            Double.random(in: 0..<1) < Tuning.quickRedCardChance ? Int.random(in: 20...88) : nil
        }
        let homeRed = redCardMinute(), awayRed = redCardMinute()

        // Goals through the match, five minutes at a time, easing off with
        // a big lead as the full engine does.
        let gulf: (Double, Double) = {
            guard let m = middle else { return (0, 0) }
            func g(_ att: Setup, _ def: Setup) -> Double {
                log(max(1, att.attack * 0.6 + att.midfield * 0.4) / max(1, def.defence * 0.7 + def.midfield * 0.3))
            }
            return (g(m.home, m.away), g(m.away, m.home))
        }()
        func easing(lead: Int, gulf: Double) -> Double {
            guard lead >= 2 else { return 1 }
            let base: Double = lead >= 4 ? 0.5 : lead == 3 ? 0.62 : 0.8
            let relief = min(1.0, max(0.0, (gulf - 0.1) / 0.3))
            return base + (1.0 - base) * relief * 0.6
        }
        func poisson(_ mean: Double) -> Int {
            guard mean > 0 else { return 0 }
            let limit = exp(-mean)
            var k = 0, p = Double.random(in: 0..<1)
            while p > limit && k < 8 { k += 1; p *= Double.random(in: 0..<1) }
            return k
        }
        var homeGoalMinutes: [Int] = [], awayGoalMinutes: [Int] = []
        func play(from start: Int, to end: Int, rateScale: Double) {
            var minute = start
            while minute <= end {
                let span = min(5, end - minute + 1)
                let lead = homeGoalMinutes.count - awayGoalMinutes.count
                var hr = homeRate * rateScale * easing(lead: lead, gulf: gulf.0)
                var ar = awayRate * rateScale * easing(lead: -lead, gulf: gulf.1)
                // Late on, the side in front protects what it has and the
                // other chases the game.
                if minute >= 65 && lead != 0 {
                    if lead > 0 { hr *= 0.85; ar *= 1.15 } else { ar *= 0.85; hr *= 1.15 }
                }
                if let r = homeRed, minute >= r { hr *= 0.72; ar *= 1.22 }
                if let r = awayRed, minute >= r { ar *= 0.72; hr *= 1.22 }
                for _ in 0..<poisson(hr * Double(span)) { homeGoalMinutes.append(minute + Int.random(in: 0..<span)) }
                for _ in 0..<poisson(ar * Double(span)) { awayGoalMinutes.append(minute + Int.random(in: 0..<span)) }
                minute += span
            }
        }
        play(from: 1, to: fullTime, rateScale: 1)
        var maxMinute = fullTime
        var shootout: PenaltyShootout?
        func level() -> Bool {
            homeGoalMinutes.count + config.homeAggregateCarry == awayGoalMinutes.count + config.awayAggregateCarry
        }
        if config.isKnockout && level() {
            // Extra time, on tired legs.
            play(from: fullTime + 1, to: fullTime + 30, rateScale: 0.8)
            maxMinute = fullTime + 30
            if level() {
                var h = 0, a = 0, kicks = 0
                while kicks < 5 || h == a {
                    if Double.random(in: 0..<1) < 0.76 { h += 1 }
                    if Double.random(in: 0..<1) < 0.76 { a += 1 }
                    kicks += 1
                    if kicks >= 5 && h != a { break }
                    if kicks > 20 { if Bool.random() { h += 1 } else { a += 1 }; break }
                }
                shootout = PenaltyShootout(home: h, away: a)
            }
        }
        homeGoalMinutes.sort(); awayGoalMinutes.sort()

        // Build the players' matches: minutes, goals, assists, cards,
        // injuries, legs and ratings.
        var events: [MatchEvent] = []
        func finish(_ side: inout SideState, subs: [(out: Int, minute: Int, player: Player)], rates: [Double],
                    drain: Double, goals: [Int], red: Int?, club: Club, isHome: Bool) {
            // Everyone who played, in one list: starters then substitutes.
            var players = side.active
            for i in players.indices { players[i].minutesPlayed = maxMinute; players[i].currentFatigue = min(100, rates[i] * Double(maxMinute)) }
            for s in subs {
                players[s.out].minutesPlayed = s.minute
                players[s.out].isSubstitutedOut = true
                players[s.out].currentFatigue = min(100, rates[s.out] * Double(s.minute))
                var on = ActiveMatchPlayer(player: s.player, slot: players[s.out].slot)
                on.minutesPlayed = maxMinute - s.minute
                on.currentFatigue = min(100, fatiguePerMinute(on, drain: drain) * Double(on.minutesPlayed))
                players.append(on)
            }
            func present(at minute: Int) -> [Int] {
                players.indices.filter { i in
                    if i < side.active.count {
                        if let s = subs.first(where: { $0.out == i }), s.minute <= minute { return false }
                        return true
                    }
                    let s = subs[i - side.active.count]
                    return s.minute <= minute
                }
            }
            func weighted(_ candidates: [Int], _ weight: (ActiveMatchPlayer) -> Double) -> Int? {
                let weights = candidates.map { weight(players[$0]) }
                let total = weights.reduce(0, +)
                guard total > 0 else { return candidates.randomElement() }
                var roll = Double.random(in: 0..<total)
                for (i, w) in zip(candidates, weights) { roll -= w; if roll < 0 { return i } }
                return candidates.last
            }
            for minute in goals {
                let here = present(at: minute).filter { players[$0].slot != .GK }
                guard let scorer = weighted(here, { shooterWeight($0) }) else { continue }
                players[scorer].goals += 1
                players[scorer].currentRating += 1.0
                var assister: Int?
                if Double.random(in: 0..<1) < 0.74 {
                    assister = weighted(here.filter { $0 != scorer }, { creatorWeight($0) })
                    if let a = assister { players[a].assists += 1; players[a].currentRating += 0.6 }
                }
                events.append(MatchEvent(minute: minute, type: .goal, clubId: club.id, playerId: players[scorer].player.id,
                                         assistPlayerId: assister.map { players[$0].player.id },
                                         shortText: "Goal: \(players[scorer].player.displayName) \(minute)'", isHomeTeam: isHome))
            }
            // Bookings, by temperament.
            for _ in 0..<poisson(Tuning.quickYellowsPerSide) {
                let minute = Int.random(in: 5...maxMinute)
                let here = present(at: minute).filter { !players[$0].isSentOff }
                guard let booked = weighted(here, { Double($0.player.attributes.aggression) * ($0.slot == .GK ? 0.2 : 1) }) else { continue }
                // A booked man is careful: most second bookings never come.
                if players[booked].yellowCards == 1 && Double.random(in: 0..<1) > 0.3 { continue }
                players[booked].yellowCards += 1
                if players[booked].yellowCards >= 2 {
                    players[booked].isSentOff = true
                    players[booked].redCardBan = 1
                    events.append(MatchEvent(minute: minute, type: .secondYellow, clubId: club.id, playerId: players[booked].player.id,
                                             shortText: "Second yellow: \(players[booked].player.displayName) \(minute)'", isHomeTeam: isHome))
                } else {
                    events.append(MatchEvent(minute: minute, type: .yellowCard, clubId: club.id, playerId: players[booked].player.id,
                                             shortText: "Booked: \(players[booked].player.displayName) \(minute)'", isHomeTeam: isHome))
                }
            }
            if let minute = red {
                let here = present(at: minute).filter { !players[$0].isSentOff && players[$0].slot != .GK }
                if let off = weighted(here, { Double($0.player.attributes.aggression) }) {
                    players[off].isSentOff = true
                    players[off].redCardBan = Double.random(in: 0..<1) < 0.6 ? 3 : 1
                    events.append(MatchEvent(minute: minute, type: .redCard, clubId: club.id, playerId: players[off].player.id,
                                             shortText: "Sent off: \(players[off].player.displayName) \(minute)'", isHomeTeam: isHome))
                }
            }
            // Knocks and strains, at the engine's rate per minute played.
            for i in players.indices where players[i].minutesPlayed > 0 {
                let base = players[i].injuryProneness
                    ?? InjuryEngine.baseMatchRisk(player: players[i].player, proneness: InjuryEngine.proneness(of: players[i].player))
                let risk = 1.3 * InjuryEngine.matchInjuryRisk(base: base, fatigue: players[i].currentFatigue, minute: 70,
                                                        pressing: club.tactics.pressing, carryingKnock: false)
                let chance = 1 - pow(1 - min(0.5, Tuning.injuryHazard * risk), Double(players[i].minutesPlayed))
                guard Double.random(in: 0..<1) < chance else { continue }
                switch InjuryEngine.matchInjury(player: players[i].player, contact: Bool.random()) {
                case .knock: break
                case .playsOn(let injury), .forcedOff(let injury):
                    players[i].player.injury = injury
                    events.append(MatchEvent(minute: Int.random(in: 1...maxMinute), type: .injury, clubId: club.id,
                                             playerId: players[i].player.id,
                                             shortText: "Injury: \(players[i].player.displayName)", isHomeTeam: isHome))
                }
            }
            // A base rating with a little individual variation, before the
            // result adjustments every match gets.
            for i in players.indices where players[i].minutesPlayed > 0 {
                players[i].currentRating += Tuning.quickBaseRating - 6.0 + gaussian() * Tuning.quickRatingSpread
                if players[i].slot == .GK { players[i].currentRating += 0.1 }
            }
            side.active = Array(players.prefix(side.active.count))
            side.departed = Array(players.dropFirst(side.active.count))
            side.goals = goals.count
        }
        let homeDrain = fatigueDrain(homeClub.tactics, weather: config.weather)
        let awayDrain = fatigueDrain(awayClub.tactics, weather: config.weather)
        finish(&home, subs: homeSubs, rates: homeRates, drain: homeDrain, goals: homeGoalMinutes, red: homeRed,
               club: homeClub, isHome: true)
        finish(&away, subs: awaySubs, rates: awayRates, drain: awayDrain, goals: awayGoalMinutes, red: awayRed,
               club: awayClub, isHome: false)
        finaliseRatings(&home, goalsFor: home.goals, goalsAgainst: away.goals)
        finaliseRatings(&away, goalsFor: away.goals, goalsAgainst: home.goals)
        events.sort { $0.minute < $1.minute }

        // The numbers, consistent with the score.
        func stats(_ side: SideState, _ club: Club, rate: Double, possession: Double, conceded: Int, opponentOnTarget: Int) -> MatchStats {
            let xg = rate * Double(maxMinute)
            let shots = max(side.goals, poisson(xg * 8.6 / 3) + poisson(xg * 8.6 / 3) + poisson(xg * 8.6 / 3))
            var onTarget = side.goals
            for _ in 0..<max(0, shots - side.goals) where Double.random(in: 0..<1) < 0.29 { onTarget += 1 }
            return MatchStats(possession: possession, shots: shots, shotsOnTarget: onTarget,
                              corners: poisson(5.0), fouls: poisson(10.5), offsides: poisson(1.9),
                              passAccuracy: passAccuracy(side, tactics: club.tactics, possession: possession),
                              tacklesWon: poisson(16), saves: max(0, opponentOnTarget - conceded),
                              xG: (xg * 100).rounded() / 100)
        }
        let homePossession = ((homeShare * 100 + gaussian() * 2.5) * 10).rounded() / 10
        var homeStats = stats(home, homeClub, rate: homeRate, possession: homePossession, conceded: away.goals, opponentOnTarget: 0)
        var awayStats = stats(away, awayClub, rate: awayRate, possession: ((100 - homePossession) * 10).rounded() / 10,
                              conceded: home.goals, opponentOnTarget: homeStats.shotsOnTarget)
        homeStats.saves = max(0, awayStats.shotsOnTarget - away.goals)
        awayStats.saves = max(0, homeStats.shotsOnTarget - home.goals)

        let everyone = home.allPlayers + away.allPlayers
        let motm = everyone.filter { $0.minutesPlayed >= 20 || $0.goals > 0 }.max { $0.currentRating < $1.currentRating }
        var ratings: [UUID: Double] = [:]
        for p in everyone where p.minutesPlayed > 0 { ratings[p.player.id] = (min(10, max(3, p.currentRating)) * 10).rounded() / 10 }
        var result = MatchResult(
            homeClubId: homeClub.id, awayClubId: awayClub.id,
            homeGoals: home.goals, awayGoals: away.goals,
            events: events, matchWeek: config.matchWeek, competition: config.competition, date: config.date,
            attendance: homeClub.finances.expectedAttendance(opponentReputation: awayClub.reputation),
            homeStats: homeStats, awayStats: awayStats,
            playerRatings: ratings, manOfTheMatch: motm?.player.id
        )
        result.shootout = shootout
        applyMatchToClub(club: &homeClub, players: home.allPlayers, opponentGoals: away.goals, motmId: motm?.player.id)
        applyMatchToClub(club: &awayClub, players: away.allPlayers, opponentGoals: home.goals, motmId: motm?.player.id)
        homeClub.seasonResults.append(result)
        awayClub.seasonResults.append(result)
        return result
    }
}


// MARK: - Pronouns

/// The commentary and the news are written about men ("he", "his"); for
/// women's football they are rewritten word by word.
public enum Pronouns {
    private static let swaps: [(String, String)] = [
        ("himself", "herself"), ("Himself", "Herself"), ("he's", "she's"), ("He's", "She's"),
        ("he'll", "she'll"), ("He'll", "She'll"), ("he'd", "she'd"), ("He'd", "She'd"),
        ("he", "she"), ("He", "She"), ("him", "her"), ("Him", "Her"), ("his", "her"), ("His", "Her"),
        ("sportsman", "sportswoman"), ("Sportsman", "Sportswoman"), ("lads", "players"), ("Lads", "Players")
    ]
    private static let patterns: [(NSRegularExpression, String)] = swaps.compactMap { from, to in
        (try? NSRegularExpression(pattern: "\\b" + NSRegularExpression.escapedPattern(for: from) + "\\b")).map { ($0, to) }
    }

    public static func feminine(_ text: String) -> String {
        guard !text.isEmpty else { return text }
        var out = text
        for (regex, replacement) in patterns {
            let range = NSRange(out.startIndex..., in: out)
            out = regex.stringByReplacingMatches(in: out, range: range, withTemplate: replacement)
        }
        return out
    }

    public static func feminine(_ event: MatchEvent) -> MatchEvent {
        var e = event
        e.shortText = feminine(e.shortText)
        e.detailText = feminine(e.detailText)
        return e
    }
}
