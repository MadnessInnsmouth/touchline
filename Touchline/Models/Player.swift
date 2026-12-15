//
//  Player.swift
//  Touchline
//
//  Created for Touchline - iOS Football Manager Game.
//  Core player model containing detailed technical, physical, mental, and goalkeeping
//  attributes, dynamic fitness/morale conditions, contract terms, and match statistics.
//

import Foundation

// MARK: - Player Model

public struct Player: Codable, Identifiable, Hashable {
    public let id: UUID
    public var firstName: String
    public var lastName: String
    public var nationality: String
    public var age: Int
    public var height: Int          // in cm
    public var weight: Int          // in kg
    public var preferredFoot: Foot
    public var positions: [Position]
    public var squadNumber: Int?
    
    // Attributes (1-99 scale)
    public var attributes: PlayerAttributes
    
    // Ability & Potential
    public var overall: Int
    public var potential: Int
    
    // Dynamic Match-to-Match Conditions
    public var form: [Double]       // Rolling window of last 5 match ratings (1.0 - 10.0)
    public var morale: Morale
    public var matchFitness: Double // 0.0 - 100.0%
    public var sharpness: Double    // 0.0 - 100.0%
    
    // Discipline & Physical Health
    public var injury: Injury?
    public var suspendedMatches: Int
    public var yellowCards: Int     // Accumulated regular season yellow cards
    
    // Season Performance
    public var seasonStats: SeasonStats
    
    // Financial & Valuation
    public var contract: Contract?
    public var value: Int           // Market valuation in GBP

    // Loan spell (nil when the player is at his own club)
    public var loan: LoanSpell?

    // The manager's stance on selling him (nil = available)
    public var transferStatus: TransferStatus?

    // Season-by-season record (newest last); kept for notable players.
    public var careerLog: [PlayerSeasonLine]?

    /// Set for women's football (optional so saves from before it load as
    /// men's players). Women and men never play for, or move to, the same
    /// clubs.
    public var female: Bool?
    public var isFemale: Bool { female ?? false }
    
    // MARK: - Initializer
    
    public init(
        id: UUID = UUID(),
        firstName: String,
        lastName: String,
        nationality: String,
        age: Int,
        height: Int,
        weight: Int,
        preferredFoot: Foot,
        positions: [Position],
        squadNumber: Int? = nil,
        attributes: PlayerAttributes,
        overall: Int? = nil,
        potential: Int,
        form: [Double] = [6.5, 6.7, 6.4],
        morale: Morale = .content,
        matchFitness: Double = 100.0,
        sharpness: Double = 90.0,
        injury: Injury? = nil,
        suspendedMatches: Int = 0,
        yellowCards: Int = 0,
        seasonStats: SeasonStats = SeasonStats(),
        contract: Contract? = nil,
        value: Int? = nil,
        female: Bool = false
    ) {
        self.id = id
        self.female = female ? true : nil
        self.firstName = firstName
        self.lastName = lastName
        self.nationality = nationality
        self.age = age
        self.height = height
        self.weight = weight
        self.preferredFoot = preferredFoot
        self.positions = positions.isEmpty ? [.CM] : positions
        self.squadNumber = squadNumber
        self.attributes = attributes
        
        let primaryPos = positions.first ?? .CM
        let calculatedOverall = overall ?? attributes.calculateOverall(for: primaryPos)
        self.overall = calculatedOverall
        self.potential = max(potential, calculatedOverall)
        
        self.form = form
        self.morale = morale
        self.matchFitness = matchFitness
        self.sharpness = sharpness
        self.injury = injury
        self.suspendedMatches = suspendedMatches
        self.yellowCards = yellowCards
        self.seasonStats = seasonStats
        self.contract = contract
        
        if let explicitValue = value {
            self.value = explicitValue
        } else {
            self.value = Player.calculateMarketValue(overall: calculatedOverall, potential: potential, age: age,
                                                     position: primaryPos, female: female)
        }
    }
    
    // MARK: - Computed Properties
    
    /// Height on the men's scale, for what height does on the pitch: women
    /// footballers average about 13 cm shorter, so a 168 cm woman is as
    /// tall among her opponents as a 181 cm man among his.
    public var pitchHeight: Int { isFemale ? height + 13 : height }

    public var displayName: String {
        guard let firstChar = firstName.first else { return lastName }
        return "\(firstChar). \(lastName)"
    }
    
    /// Single-name players (e.g. "Richarlison") have an empty first name.
    public var fullName: String {
        return firstName.isEmpty ? lastName : "\(firstName) \(lastName)"
    }

    /// Stable signature used to detect the same player appearing more than once.
    public var dedupeKey: String {
        return "\(firstName.lowercased())|\(lastName.lowercased())|\(age)"
    }
    
    public var primaryPosition: Position {
        return positions.first ?? .CM
    }
    
    /// Six headline attribute ratings for this player (GK-specific for keepers).
    public var faceStats: [PlayerAttributes.FaceStat] {
        attributes.faceStats(for: primaryPosition)
    }
    
    /// Stable deterministic seed for procedural face generation.
    /// Uses an FNV-1a hash of the UUID string so the face is identical across launches
    /// (unlike Swift's `hashValue`, which is randomized per process).
    public var faceSeed: UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in id.uuidString.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return hash
    }
    
    public var isInjured: Bool {
        return injury != nil
    }
    
    public var isSuspended: Bool {
        return suspendedMatches > 0
    }
    
    public var isAvailable: Bool {
        return !isInjured && !isSuspended
    }
    
    public var averageForm: Double {
        guard !form.isEmpty else { return 6.0 }
        let sum = form.reduce(0.0, +)
        return sum / Double(form.count)
    }
    
    public var wage: Int {
        return contract?.wage ?? 0
    }

    /// True while the player is spending a season on loan at another club.
    public var isOnLoan: Bool { loan != nil }

    /// The weekly amount the club he is playing for actually pays. A
    /// borrowing club covers only its agreed share of a loanee's wage.
    public var payrollWage: Int {
        guard let loan else { return wage }
        return wage * max(0, min(100, loan.wageSharePercent)) / 100
    }
    
    public var formattedValue: String {
        return Player.formatCurrency(value)
    }
    
    public var formattedWage: String {
        return "\(Player.formatCurrency(wage))/w"
    }
    
    public var formattedHeight: String {
        return "\(height) cm"
    }
    
    public var formattedWeight: String {
        return "\(weight) kg"
    }
    
    public var statusBadgeText: String {
        if let inj = injury {
            return "\(inj.type.displayName) (\(inj.timeOutText))"
        }
        if suspendedMatches > 0 {
            return "Suspended (\(suspendedMatches) \(suspendedMatches == 1 ? "match" : "matches"))"
        }
        let moraleNote = morale == .content ? "" : " • \(morale.displayName)"
        if matchFitness < 70 {
            return "Tired (\(Int(matchFitness))%)\(moraleNote)"
        }
        return "Fitness \(Int(matchFitness))%\(moraleNote)"
    }

    /// Severity of the player's current status, for colour-coding.
    public var statusSeverity: Int {
        if injury != nil || suspendedMatches > 0 { return 2 }
        if matchFitness < 70 || morale == .unhappy || morale == .furious { return 1 }
        return 0
    }
    
    // MARK: - State Mutation Methods
    
    /// Records match performance data and updates rolling form and seasonal totals.
    public mutating func recordMatch(
        rating: Double,
        minutes: Int,
        goals: Int = 0,
        assists: Int = 0,
        yellowCard: Bool = false,
        redCard: Bool = false,
        cleanSheet: Bool = false,
        goalsConceded: Int = 0,
        isMotm: Bool = false,
        redCardBan: Int = 3,
        matchFatigue: Double? = nil
    ) {
        seasonStats.appearances += 1
        seasonStats.minutesPlayed += minutes
        seasonStats.goals += goals
        seasonStats.assists += assists
        seasonStats.cleanSheets += cleanSheet ? 1 : 0
        seasonStats.goalsConceded += goalsConceded
        seasonStats.manOfTheMatch += isMotm ? 1 : 0
        
        let previousTotalScore = seasonStats.averageRating * Double(seasonStats.appearances - 1)
        seasonStats.averageRating = (previousTotalScore + rating) / Double(seasonStats.appearances)
        
        form.append(rating)
        if form.count > 5 {
            form.removeFirst()
        }
        
        // Fatigue depletion: what the match took out of him (a high press and
        // a full ninety cost more than a late cameo).
        let fatigueLoss: Double
        if let matchFatigue {
            fatigueLoss = minutes > 0 ? 6.0 + matchFatigue * 0.65 : 0
        } else {
            let staminaFactor = Double(attributes.stamina) / 100.0
            fatigueLoss = (Double(minutes) / 90.0) * (30.0 - (staminaFactor * 12.0))
        }
        matchFitness = max(0.0, matchFitness - fatigueLoss)
        sharpness = min(100.0, sharpness + (Double(minutes) / 90.0) * 8.0)
        
        // Disciplinary tracking
        if yellowCard {
            yellowCards += 1
            seasonStats.yellowCards += 1
            if yellowCards % 5 == 0 {
                suspendedMatches += 1
            }
        }
        
        // A second yellow is a one-match ban; a straight red one to three,
        // depending on the offence.
        if redCard {
            seasonStats.redCards += 1
            suspendedMatches += max(1, redCardBan)
        }
        
        // Morale impact from match performance
        if rating >= 8.0 {
            boostMorale()
        } else if rating <= 5.0 {
            dampenMorale()
        }
    }
    
    /// Simulates weekly natural regeneration for fitness, sharpness decay, and injury recovery.
    public mutating func advanceWeekRecovery() {
        advanceDays(7, injuryRecoveryRate: 1.0)
    }

    /// The days between matches: injuries heal (faster with good medical
    /// staff), tired legs recover about five points a day, and a player
    /// who is not playing slowly loses his edge. Two games a week wear a
    /// player down; one a week he recovers fully.
    public mutating func advanceDays(_ days: Int, injuryRecoveryRate: Double) {
        guard days > 0 else { return }
        if injury != nil {
            InjuryEngine.recover(&self, days: days, rate: injuryRecoveryRate)
        } else {
            let perDay = 3.5 + Double(attributes.stamina) * 0.025
            matchFitness = min(100.0, matchFitness + perDay * Double(days))
        }
        sharpness = max(30.0, sharpness - 0.35 * Double(days))
    }
    
    public mutating func recoverFitness(amount: Double) {
        matchFitness = min(100.0, matchFitness + amount)
    }
    
    public mutating func consumeFitness(amount: Double) {
        matchFitness = max(0.0, matchFitness - amount)
    }
    
    public mutating func boostMorale() {
        switch morale {
        case .furious: morale = .unhappy
        case .unhappy: morale = .content
        case .content: morale = .happy
        case .happy, .delighted: morale = .delighted
        }
    }
    
    public mutating func dampenMorale() {
        switch morale {
        case .delighted: morale = .happy
        case .happy: morale = .content
        case .content: morale = .unhappy
        case .unhappy, .furious: morale = .furious
        }
    }
    
    // MARK: - Currency Formatting Helper
    
    /// An amount (held in pounds) in the currency of the user's league.
    public static func formatCurrency(_ amount: Int) -> String {
        formatCurrency(amount, in: Currency.active)
    }

    /// Money in a given currency, whatever the user's club uses: the club
    /// picker shows a Spanish club's budget in euros before you sign.
    public static func formatCurrency(_ amount: Int, in c: Currency) -> String {
        let value = Double(amount) * c.rate
        let sign = value < 0 ? "-" : ""
        let v = abs(value)
        if v >= 1_000_000_000 {
            return sign + c.symbol + String(format: "%.2fB", v / 1_000_000_000)
        } else if v >= 1_000_000 {
            return sign + c.symbol + String(format: "%.1fM", v / 1_000_000)
        } else if v >= 1_000 {
            return sign + c.symbol + "\(Int(v / 1_000))K"
        } else {
            return sign + c.symbol + "\(Int(v))"
        }
    }

    /// A VoiceOver-friendly spoken amount, e.g. "96 million pounds".
    public static func spokenCurrency(_ amount: Int) -> String {
        spokenCurrency(amount, in: Currency.active)
    }

    public static func spokenCurrency(_ amount: Int, in c: Currency) -> String {
        let value = Double(amount) * c.rate
        let sign = value < 0 ? "minus " : ""
        let v = abs(value)
        if v >= 1_000_000 {
            let rounded = (v / 1_000_000 * 10).rounded() / 10
            if rounded == rounded.rounded() {
                return "\(sign)\(Int(rounded)) million \(c.name)"
            }
            return sign + String(format: "%.1f million ", rounded) + c.name
        } else if v >= 1_000 {
            return "\(sign)\(Int(v / 1_000)) thousand \(c.name)"
        } else {
            return "\(sign)\(Int(v)) \(c.name)"
        }
    }
        // MARK: - Valuation Calculation
    
    /// Women's football's fees run at about one and a half per cent of the
    /// men's game for the same rating: the record is about £1m (Naomi Girma,
    /// Olivia Smith), where a men's star of that level costs £70m or more.
    public static func calculateMarketValue(overall: Int, potential: Int, age: Int, position: Position,
                                            female: Bool) -> Int {
        let men = calculateMarketValue(overall: overall, potential: potential, age: age, position: position)
        return female ? max(2_000, Int(Double(men) * 0.015)) : men
    }

    public static func calculateMarketValue(overall: Int, potential: Int, age: Int, position: Position) -> Int {
        var baseValue: Double
        
        switch overall {
        case 85...99:
            baseValue = 50_000_000.0 + Double(overall - 85) * 8_000_000.0
        case 75...84:
            baseValue = 12_000_000.0 + Double(overall - 75) * 3_800_000.0
        case 65...74:
            baseValue = 2_000_000.0 + Double(overall - 65) * 1_000_000.0
        case 55...64:
            baseValue = 350_000.0 + Double(overall - 55) * 165_000.0
        default:
            baseValue = max(20_000.0, Double(overall) * 6_000.0)
        }
        
        // Age factor: youth premium vs twilight discount
        let ageFactor: Double
        if age <= 21 {
            let upside = max(0, potential - overall)
            ageFactor = 1.35 + (Double(upside) * 0.05)
        } else if age <= 25 {
            ageFactor = 1.20
        } else if age <= 29 {
            ageFactor = 1.00
        } else if age <= 32 {
            ageFactor = 0.65
        } else {
            ageFactor = 0.30
        }
        
        // Position scarcity factor
        let posFactor: Double
        switch position {
        case .ST, .CF: posFactor = 1.20
        case .CAM, .LW, .RW, .LM, .RM: posFactor = 1.15
        case .CM, .CDM: posFactor = 1.00
        case .CB, .LB, .RB, .LWB, .RWB: posFactor = 0.90
        case .GK: posFactor = 0.75
        }
        
        let calculated = baseValue * ageFactor * posFactor
        return max(15_000, Int(calculated))
    }

    /// A believable weekly wage for a player. Scales steeply with ability so
    /// elite players earn six figures while squad players earn a modest sum.
    public static func calculateWage(overall: Int, age: Int, tier: LeagueTier) -> Int {
        // Base curve, Premier League money: a 75-overall squad player earns
        // about £45k a week, an 85 about £150k and a 95-overall superstar
        // over £500k, as Haaland does.
        let curve = 1_150.0 * pow(1.13, Double(max(0, overall - 45)))
        let weekly0 = curve * wageLevel(for: tier)
        // Younger players earn slightly less for the same ability.
        let ageFactor = age < 21 ? 0.75 : (age < 24 ? 0.9 : 1.0)
        let weekly = weekly0 * ageFactor
        return max(500, Int((weekly / 100).rounded() * 100))
    }

    /// The pay scale before the real-economy update, kept to re-base wages
    /// in older saves.
    static func legacyWage(overall: Int, age: Int, tier: LeagueTier) -> Int {
        let curve = 1_309.0 * pow(1.117, Double(max(0, overall - 45)))
        let countryFactor: Double
        switch tier.country {
        case .england, .spain, .italy, .germany: countryFactor = 1.0
        case .france: countryFactor = 0.8
        case .portugal, .netherlands, .turkey, .scotland, .belgium: countryFactor = 0.6
        default: countryFactor = 0.45
        }
        let levelFactor: Double = [1: 1.0, 2: 0.35, 3: 0.40][tier.level] ?? 0.50
        let ageFactor = age < 21 ? 0.75 : (age < 24 ? 0.9 : 1.0)
        return max(500, Int((curve * countryFactor * levelFactor * ageFactor / 100).rounded() * 100))
    }

    /// What a division pays for the same ability, relative to the Premier
    /// League. The Championship pays nearly top-flight money (wages there
    /// run close to turnover); the Saudi Pro League pays more; most second
    /// tiers abroad pay well under half.
    public static func wageLevel(for tier: LeagueTier) -> Double {
        // Women's football pays a small fraction of the men's game for the
        // same rating: WSL minimum £40k a year (about £770 a week) and stars
        // on £300-500k; NWSL clubs work to a $3.3m salary cap.
        switch tier {
        case .engW1: return 0.04
        case .engW2: return 0.012
        case .usaW1: return 0.045
        case .espW1, .fraW1: return 0.025
        case .gerW1: return 0.02
        case .itaW1: return 0.012
        default: break
        }
        let country: Double
        switch tier.country {
        case .england: country = 1.0
        case .saudiArabia: country = 1.15
        case .spain, .germany, .italy: country = 0.82
        case .france: country = 0.7
        case .portugal, .netherlands, .turkey: country = 0.55
        case .scotland, .belgium, .brazil, .mexico, .unitedStates, .russia: country = 0.45
        case .argentina, .austria, .switzerland, .denmark, .greece, .japan: country = 0.36
        default: country = 0.3
        }
        let level: Double
        switch (tier.country, tier.level) {
        case (_, 1): level = 1.0
        case (.england, 2): level = 0.95
        case (.england, 3): level = 0.8
        case (.england, _): level = 0.7
        case (_, 2): level = 0.5
        case (_, 3): level = 0.42
        default: level = 0.38
        }
        return country * level
    }
}

// MARK: - Player Attributes

public struct PlayerAttributes: Codable, Hashable {
    // Technical
    public var passing: Int
    public var shooting: Int
    public var dribbling: Int
    public var firstTouch: Int
    public var crossing: Int
    public var freeKicks: Int
    public var penalties: Int
    public var heading: Int
    public var longShots: Int
    public var tackling: Int
    public var marking: Int
    
    // Physical
    public var pace: Int
    public var stamina: Int
    public var strength: Int
    public var agility: Int
    public var jumping: Int
    public var balance: Int
    
    // Mental
    public var vision: Int
    public var composure: Int
    public var decisions: Int
    public var workRate: Int
    public var aggression: Int
    public var leadership: Int
    public var teamwork: Int
    public var positioning: Int
    public var offTheBall: Int
    public var concentration: Int
    
    // Goalkeeping (GK specific)
    public var reflexes: Int
    public var handling: Int
    public var gkPositioning: Int
    public var oneOnOnes: Int
    public var kicking: Int
    public var commandOfArea: Int
    
    public init(
        passing: Int = 50,
        shooting: Int = 50,
        dribbling: Int = 50,
        firstTouch: Int = 50,
        crossing: Int = 50,
        freeKicks: Int = 50,
        penalties: Int = 50,
        heading: Int = 50,
        longShots: Int = 50,
        tackling: Int = 50,
        marking: Int = 50,
        pace: Int = 50,
        stamina: Int = 50,
        strength: Int = 50,
        agility: Int = 50,
        jumping: Int = 50,
        balance: Int = 50,
        vision: Int = 50,
        composure: Int = 50,
        decisions: Int = 50,
        workRate: Int = 50,
        aggression: Int = 50,
        leadership: Int = 50,
        teamwork: Int = 50,
        positioning: Int = 50,
        offTheBall: Int = 50,
        concentration: Int = 50,
        reflexes: Int = 15,
        handling: Int = 15,
        gkPositioning: Int = 15,
        oneOnOnes: Int = 15,
        kicking: Int = 15,
        commandOfArea: Int = 15
    ) {
        self.passing = passing
        self.shooting = shooting
        self.dribbling = dribbling
        self.firstTouch = firstTouch
        self.crossing = crossing
        self.freeKicks = freeKicks
        self.penalties = penalties
        self.heading = heading
        self.longShots = longShots
        self.tackling = tackling
        self.marking = marking
        
        self.pace = pace
        self.stamina = stamina
        self.strength = strength
        self.agility = agility
        self.jumping = jumping
        self.balance = balance
        
        self.vision = vision
        self.composure = composure
        self.decisions = decisions
        self.workRate = workRate
        self.aggression = aggression
        self.leadership = leadership
        self.teamwork = teamwork
        self.positioning = positioning
        self.offTheBall = offTheBall
        self.concentration = concentration
        
        self.reflexes = reflexes
        self.handling = handling
        self.gkPositioning = gkPositioning
        self.oneOnOnes = oneOnOnes
        self.kicking = kicking
        self.commandOfArea = commandOfArea
    }
    
    // MARK: - Category Averages
    
    public var technicalAverage: Double {
        let stats = [passing, shooting, dribbling, firstTouch, crossing, freeKicks, penalties, heading, longShots, tackling, marking]
        return Double(stats.reduce(0, +)) / Double(stats.count)
    }
    
    public var physicalAverage: Double {
        let stats = [pace, stamina, strength, agility, jumping, balance]
        return Double(stats.reduce(0, +)) / Double(stats.count)
    }
    
    public var mentalAverage: Double {
        let stats = [vision, composure, decisions, workRate, aggression, leadership, teamwork, positioning, offTheBall, concentration]
        return Double(stats.reduce(0, +)) / Double(stats.count)
    }
    
    public var gkAverage: Double {
        let stats = [reflexes, handling, gkPositioning, oneOnOnes, kicking, commandOfArea]
        return Double(stats.reduce(0, +)) / Double(stats.count)
    }
    
    // MARK: - FIFA-Style Face Stats
    
    /// A single headline attribute shown on a compact player card.
    public struct FaceStat: Identifiable, Hashable {
        public let code: String      // e.g. "PAC"
        public let label: String     // e.g. "Pace"
        public let value: Int        // 1-99
        
        public var id: String { code }
        
        public init(code: String, label: String, value: Int) {
            self.code = code
            self.label = label
            self.value = value
        }
    }
    
    private func blend(_ values: [(Int, Double)]) -> Int {
        let total = values.reduce(0.0) { $0 + Double($1.0) * $1.1 }
        let weight = values.reduce(0.0) { $0 + $1.1 }
        guard weight > 0 else { return 50 }
        return min(99, max(1, Int((total / weight).rounded())))
    }
    
    /// Outfield face stats: Pace, Shooting, Passing, Dribbling, Defending, Physical.
    public var outfieldFaceStats: [FaceStat] {
        [
            FaceStat(code: "PAC", label: "Pace", value: blend([(pace, 0.55), (agility, 0.25), (balance, 0.20)])),
            FaceStat(code: "SHO", label: "Shooting", value: blend([(shooting, 0.55), (longShots, 0.20), (composure, 0.25)])),
            FaceStat(code: "PAS", label: "Passing", value: blend([(passing, 0.55), (vision, 0.25), (crossing, 0.20)])),
            FaceStat(code: "DRI", label: "Dribbling", value: blend([(dribbling, 0.55), (firstTouch, 0.25), (agility, 0.20)])),
            FaceStat(code: "DEF", label: "Defending", value: blend([(tackling, 0.45), (marking, 0.35), (heading, 0.20)])),
            FaceStat(code: "PHY", label: "Physical", value: blend([(strength, 0.45), (jumping, 0.25), (stamina, 0.30)]))
        ]
    }
    
    /// Goalkeeper face stats: Diving, Handling, Kicking, Reflexes, Speed, Positioning.
    public var goalkeeperFaceStats: [FaceStat] {
        [
            FaceStat(code: "DIV", label: "Diving", value: blend([(reflexes, 0.40), (agility, 0.30), (jumping, 0.30)])),
            FaceStat(code: "HAN", label: "Handling", value: blend([(handling, 0.65), (commandOfArea, 0.20), (strength, 0.15)])),
            FaceStat(code: "KIC", label: "Kicking", value: blend([(kicking, 0.60), (passing, 0.40)])),
            FaceStat(code: "REF", label: "Reflexes", value: blend([(reflexes, 0.70), (oneOnOnes, 0.30)])),
            FaceStat(code: "SPD", label: "Speed", value: blend([(pace, 0.60), (agility, 0.40)])),
            FaceStat(code: "POS", label: "Positioning", value: blend([(gkPositioning, 0.60), (positioning, 0.25), (concentration, 0.15)]))
        ]
    }
    
    /// Returns the correct set of six face stats for the given position.
    public func faceStats(for position: Position) -> [FaceStat] {
        position == .GK ? goalkeeperFaceStats : outfieldFaceStats
    }
    
    // MARK: - Position-Specific Overall Rating Calculation
    
    public func calculateOverall(for position: Position) -> Int {
        let rating: Double
        
        switch position {
        case .GK:
            rating = (Double(reflexes) * 0.28) +
                     (Double(handling) * 0.22) +
                     (Double(gkPositioning) * 0.20) +
                     (Double(oneOnOnes) * 0.12) +
                     (Double(commandOfArea) * 0.10) +
                     (Double(kicking) * 0.08)
            
        case .CB:
            rating = (Double(tackling) * 0.22) +
                     (Double(marking) * 0.18) +
                     (Double(heading) * 0.14) +
                     (Double(strength) * 0.14) +
                     (Double(positioning) * 0.12) +
                     (Double(jumping) * 0.10) +
                     (Double(pace) * 0.10)
            
        case .LB, .RB:
            rating = (Double(pace) * 0.20) +
                     (Double(stamina) * 0.16) +
                     (Double(tackling) * 0.16) +
                     (Double(crossing) * 0.14) +
                     (Double(marking) * 0.12) +
                     (Double(positioning) * 0.12) +
                     (Double(workRate) * 0.10)
            
        case .LWB, .RWB:
            rating = (Double(pace) * 0.22) +
                     (Double(stamina) * 0.18) +
                     (Double(crossing) * 0.18) +
                     (Double(dribbling) * 0.12) +
                     (Double(tackling) * 0.12) +
                     (Double(workRate) * 0.10) +
                     (Double(positioning) * 0.08)
            
        case .CDM:
            rating = (Double(tackling) * 0.20) +
                     (Double(positioning) * 0.16) +
                     (Double(passing) * 0.16) +
                     (Double(stamina) * 0.14) +
                     (Double(marking) * 0.12) +
                     (Double(strength) * 0.12) +
                     (Double(teamwork) * 0.10)
            
        case .CM:
            rating = (Double(passing) * 0.20) +
                     (Double(vision) * 0.16) +
                     (Double(stamina) * 0.14) +
                     (Double(firstTouch) * 0.14) +
                     (Double(dribbling) * 0.12) +
                     (Double(decisions) * 0.12) +
                     (Double(tackling) * 0.12)
            
        case .CAM:
            rating = (Double(vision) * 0.22) +
                     (Double(passing) * 0.20) +
                     (Double(dribbling) * 0.16) +
                     (Double(shooting) * 0.14) +
                     (Double(firstTouch) * 0.14) +
                     (Double(composure) * 0.14)
            
        case .LM, .RM:
            rating = (Double(pace) * 0.22) +
                     (Double(crossing) * 0.18) +
                     (Double(dribbling) * 0.18) +
                     (Double(stamina) * 0.14) +
                     (Double(passing) * 0.14) +
                     (Double(workRate) * 0.14)
            
        case .LW, .RW:
            rating = (Double(pace) * 0.24) +
                     (Double(dribbling) * 0.22) +
                     (Double(crossing) * 0.14) +
                     (Double(shooting) * 0.14) +
                     (Double(agility) * 0.14) +
                     (Double(firstTouch) * 0.12)
            
        case .ST:
            rating = (Double(shooting) * 0.28) +
                     (Double(composure) * 0.18) +
                     (Double(heading) * 0.14) +
                     (Double(offTheBall) * 0.14) +
                     (Double(pace) * 0.14) +
                     (Double(strength) * 0.12)
            
        case .CF:
            rating = (Double(shooting) * 0.24) +
                     (Double(dribbling) * 0.18) +
                     (Double(firstTouch) * 0.18) +
                     (Double(passing) * 0.14) +
                     (Double(vision) * 0.14) +
                     (Double(composure) * 0.12)
        }
        
        return min(99, max(1, Int(round(rating))))
    }
}

// MARK: - Season Stats

public struct SeasonStats: Codable, Hashable {
    public var appearances: Int
    public var goals: Int
    public var assists: Int
    public var cleanSheets: Int
    public var yellowCards: Int
    public var redCards: Int
    public var averageRating: Double
    public var minutesPlayed: Int
    public var manOfTheMatch: Int
    
    public init(
        appearances: Int = 0,
        goals: Int = 0,
        assists: Int = 0,
        cleanSheets: Int = 0,
        yellowCards: Int = 0,
        redCards: Int = 0,
        averageRating: Double = 0.0,
        minutesPlayed: Int = 0,
        manOfTheMatch: Int = 0
    ) {
        self.appearances = appearances
        self.goals = goals
        self.assists = assists
        self.cleanSheets = cleanSheets
        self.yellowCards = yellowCards
        self.redCards = redCards
        self.averageRating = averageRating
        self.minutesPlayed = minutesPlayed
        self.manOfTheMatch = manOfTheMatch
    }

    /// Goals let in while he was in goal (keepers).
    public var goalsConceded: Int = 0

    private enum CodingKeys: String, CodingKey {
        case appearances, goals, assists, cleanSheets, yellowCards, redCards
        case averageRating, minutesPlayed, manOfTheMatch, goalsConceded
    }

    // Saves from before goals conceded were tracked still load.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        appearances = try c.decodeIfPresent(Int.self, forKey: .appearances) ?? 0
        goals = try c.decodeIfPresent(Int.self, forKey: .goals) ?? 0
        assists = try c.decodeIfPresent(Int.self, forKey: .assists) ?? 0
        cleanSheets = try c.decodeIfPresent(Int.self, forKey: .cleanSheets) ?? 0
        yellowCards = try c.decodeIfPresent(Int.self, forKey: .yellowCards) ?? 0
        redCards = try c.decodeIfPresent(Int.self, forKey: .redCards) ?? 0
        averageRating = try c.decodeIfPresent(Double.self, forKey: .averageRating) ?? 0
        minutesPlayed = try c.decodeIfPresent(Int.self, forKey: .minutesPlayed) ?? 0
        manOfTheMatch = try c.decodeIfPresent(Int.self, forKey: .manOfTheMatch) ?? 0
        goalsConceded = try c.decodeIfPresent(Int.self, forKey: .goalsConceded) ?? 0
    }
}

extension Player {
    /// This season's numbers in a line: clean sheets and goals conceded for
    /// a keeper, goals and assists for everyone else.
    public var seasonStatSummary: String {
        let s = seasonStats
        if primaryPosition == .GK {
            return "\(s.appearances) apps • \(s.cleanSheets) clean sheet\(s.cleanSheets == 1 ? "" : "s") • \(s.goalsConceded) conceded"
        }
        return "\(s.appearances) apps • \(s.goals) goal\(s.goals == 1 ? "" : "s") • \(s.assists) assist\(s.assists == 1 ? "" : "s")"
    }
}

// MARK: - Contract

/// One season of a player's career.
public struct PlayerSeasonLine: Codable, Hashable, Identifiable {
    public var id: String { season + club }
    public var season: String
    public var club: String
    public var appearances: Int
    public var goals: Int
    public var assists: Int
    public var averageRating: Double
    public var overall: Int
    /// For keepers (absent in older saves).
    public var cleanSheets: Int? = nil
    public var goalsConceded: Int? = nil
}

/// A season-long loan: the player trains and plays for the borrowing club,
/// which pays an agreed share of his wage, and returns to his parent club
/// when the season ends (or when he is recalled in a transfer window).
public struct LoanSpell: Codable, Hashable {
    public var parentClubId: UUID
    public var parentClubName: String
    public var startDate: String
    public var wageSharePercent: Int
    public var loanFee: Int
    /// The borrowing club may sign him permanently for this fee.
    public var buyOptionFee: Int?
    /// The borrowing club must sign him for this fee when the loan ends.
    public var obligationFee: Int?

    public init(parentClubId: UUID, parentClubName: String, startDate: String, wageSharePercent: Int, loanFee: Int = 0,
                buyOptionFee: Int? = nil, obligationFee: Int? = nil) {
        self.parentClubId = parentClubId
        self.parentClubName = parentClubName
        self.startDate = startDate
        self.wageSharePercent = wageSharePercent
        self.loanFee = loanFee
        self.buyOptionFee = buyOptionFee
        self.obligationFee = obligationFee
    }
}

public struct Contract: Codable, Hashable {
    public var wage: Int                  // Weekly in GBP
    public var yearsRemaining: Int
    public var releaseClause: Int?
    public var sellOnPercentage: Double?  // e.g. 0.15 for 15%
    /// Club entitled to a share of the next transfer fee when a sell-on clause
    /// exists. Kept on the player's contract because this game stores the
    /// obligation with the player rather than a separate transfer agreement.
    public var formerClubId: UUID?
    public var signingDate: String        // "YYYY-MM"
    
    public init(
        wage: Int,
        yearsRemaining: Int,
        releaseClause: Int? = nil,
        sellOnPercentage: Double? = nil,
        formerClubId: UUID? = nil,
        signingDate: String = "2024-07"
    ) {
        self.wage = wage
        self.yearsRemaining = yearsRemaining
        self.releaseClause = releaseClause
        self.sellOnPercentage = sellOnPercentage
        self.formerClubId = formerClubId
        self.signingDate = signingDate
    }
}

// MARK: - Injury

public struct Injury: Codable, Hashable {
    public var type: InjuryType
    /// Days until he is fit to play.
    public var daysRemaining: Int
    /// The length of the lay-off when it happened.
    public var totalDays: Int
    /// Part-days of healing carried between updates.
    var carry: Double = 0

    public init(type: InjuryType, days: Int) {
        self.type = type
        self.daysRemaining = max(1, days)
        self.totalDays = max(1, days)
    }

    public init(type: InjuryType, weeksRemaining: Int) {
        self.init(type: type, days: max(1, weeksRemaining) * 7)
    }

    /// Whole weeks out, rounded up (for older screens and messages).
    public var weeksRemaining: Int {
        get { max(1, Int((Double(daysRemaining) / 7.0).rounded(.up))) }
        set { daysRemaining = max(1, newValue * 7) }
    }

    /// "4 days", "2 weeks", "3 months".
    public var timeOutText: String {
        Injury.durationText(days: daysRemaining)
    }

    public static func durationText(days: Int) -> String {
        if days <= 1 { return "1 day" }
        if days < 14 { return "\(days) days" }
        if days < 63 { return "\(Int((Double(days) / 7.0).rounded())) weeks" }
        return "\(Int((Double(days) / 30.0).rounded())) months"
    }

    public var description: String {
        "\(type.displayName) (\(timeOutText) remaining)"
    }

    private enum CodingKeys: String, CodingKey { case type, daysRemaining, totalDays, weeksRemaining }

    /// Saves from before injuries were counted in days hold whole weeks.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        type = try c.decode(InjuryType.self, forKey: .type)
        if let days = try c.decodeIfPresent(Int.self, forKey: .daysRemaining) {
            daysRemaining = max(1, days)
        } else {
            daysRemaining = max(1, (try c.decodeIfPresent(Int.self, forKey: .weeksRemaining) ?? 1) * 7)
        }
        totalDays = try c.decodeIfPresent(Int.self, forKey: .totalDays) ?? daysRemaining
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(type, forKey: .type)
        try c.encode(daysRemaining, forKey: .daysRemaining)
        try c.encode(totalDays, forKey: .totalDays)
        try c.encode(weeksRemaining, forKey: .weeksRemaining)
    }
}

// MARK: - Seasonal Development

extension PlayerAttributes {
    /// Every attribute, for uniform seasonal adjustments.
    fileprivate static let allKeyPaths: [WritableKeyPath<PlayerAttributes, Int>] = [
        \.passing, \.shooting, \.dribbling, \.firstTouch, \.crossing, \.freeKicks,
        \.penalties, \.heading, \.longShots, \.tackling, \.marking,
        \.pace, \.stamina, \.strength, \.agility, \.jumping, \.balance,
        \.vision, \.composure, \.decisions, \.workRate, \.aggression, \.leadership,
        \.teamwork, \.positioning, \.offTheBall, \.concentration,
        \.reflexes, \.handling, \.gkPositioning, \.oneOnOnes, \.kicking, \.commandOfArea
    ]

    /// Physical attributes fade first as a player ages.
    fileprivate static let physicalKeyPaths: [WritableKeyPath<PlayerAttributes, Int>] = [
        \.pace, \.stamina, \.agility, \.balance, \.jumping
    ]

    /// Mental attributes keep improving into a player's late twenties.
    fileprivate static let mentalKeyPaths: [WritableKeyPath<PlayerAttributes, Int>] = [
        \.decisions, \.composure, \.positioning, \.leadership, \.concentration
    ]

    /// Shifts all attributes by `delta`, ageing physical and mental traits
    /// realistically: veterans lose pace before vision, young players gain
    /// composure as they mature.
    fileprivate mutating func applySeasonalChange(delta: Int, age: Int) {
        for keyPath in Self.allKeyPaths {
            self[keyPath: keyPath] = Swift.min(99, Swift.max(1, self[keyPath: keyPath] + delta))
        }
        // Legs go from 35; until then fitness is maintained.
        if age >= 35 && age < 40 {
            for keyPath in Self.physicalKeyPaths {
                self[keyPath: keyPath] = Swift.max(1, self[keyPath: keyPath] - 1)
            }
        }
        if age <= 27 {
            for keyPath in Self.mentalKeyPaths {
                self[keyPath: keyPath] = Swift.min(99, self[keyPath: keyPath] + 1)
            }
        }
    }
}

extension Player {
    /// Ages a player through one summer of development. Young players grow
    /// toward their potential (faster with regular football), peak-age players
    /// hold steady, and veterans decline. Market value is re-rated to match.
    ///
    /// Call after `age` has been incremented for the new season. `appearances`
    /// is last season's league appearance count.
    public mutating func applySeasonalDevelopment(appearances: Int, trainingLevel: Int = 2, averageRating: Double = 0,
                                                  goals: Int = 0, assists: Int = 0, cleanSheets: Int = 0) {
        // How good his season really was: his average rating, plus credit
        // for goals and assists (or clean sheets for a keeper). A striker
        // scoring every other game has had a great season even on 7.0s.
        var performance = averageRating
        if appearances > 0 {
            if primaryPosition == .GK {
                let rate = Double(cleanSheets) / Double(appearances)
                performance += rate >= 0.45 ? 0.35 : rate >= 0.3 ? 0.15 : 0
            } else {
                let involvement = (Double(goals) + Double(assists) * 0.6) / Double(appearances)
                performance += involvement >= 0.8 ? 0.6 : involvement >= 0.55 ? 0.4 : involvement >= 0.35 ? 0.2 : 0
            }
        }
        let played = appearances >= 10 && averageRating > 0
        let great = played && performance >= 7.6
        let good = played && performance >= 7.2
        let poor = played && performance < 6.4

        // Dynamic potential, at any age: a great season raises the ceiling
        // (most for young players), a poor one lowers it.
        if played {
            var shift = 0
            // Past 29 a player's ceiling is where he is: a great season at 32
            // keeps him there, it does not make him better.
            if great {
                shift = age <= 24 ? Int.random(in: 2...5) : age <= 29 ? Int.random(in: 1...2) : 0
            } else if good {
                shift = age <= 24 ? Int.random(in: 1...3) : age <= 29 ? Int.random(in: 0...1) : 0
            } else if performance >= 6.9 {
                shift = age <= 24 ? Int.random(in: 0...1) : 0
            } else if performance < 6.0 {
                shift = -Int.random(in: 1...3)
            } else if poor {
                shift = -Int.random(in: 0...2)
            }
            // Regulars earn more of a bump than squad players.
            if shift > 0 && appearances >= 25 { shift += 1 }
            // The very top is reserved for the very few.
            if shift > 0 && potential >= 92 { shift = (shift + 1) / 2 }
            // A great season always leaves at least a little room to grow.
            if shift > 0 { potential = Swift.max(potential + shift, overall + (great ? 2 : 1)) }
            else { potential += shift }
            potential = Swift.min(99, Swift.max(overall, potential))
        }
        let headroom = Swift.max(0, potential - overall)

        // The real ageing curve: growth to the mid-twenties, a peak from
        // about 26 to 29, then a decline that starts gently at 30 and
        // steepens after 33 (a good season slows it). Players only used to
        // decline from 35, so the stars of 28-34 kept improving and the
        // number of 90-rated players quintupled in three seasons.
        var delta: Int
        switch age {
        // (Some of a young player's growth now comes month by month on the
        // training ground during the season, so the summer jump is smaller.)
        case ..<20: delta = Int.random(in: 0...3)
        case 20...22: delta = Int.random(in: 0...2)
        case 23...25: delta = poor ? 0 : Int.random(in: 0...2)
        case 26...27: delta = poor ? Int.random(in: -1...0) : (good ? Int.random(in: 0...1) : 0)
        case 28...29: delta = poor ? -1 : (good ? Int.random(in: 0...1) : Int.random(in: -1...0))
        case 30...31: delta = good ? Int.random(in: -1...0) : Int.random(in: -2...(-1)) + (poor ? 0 : 1)
        case 32...33: delta = good ? -1 : Int.random(in: -2...(-1)) - (poor ? 1 : 0)
        case 34...35: delta = Int.random(in: -3...(-1)) - (poor ? 1 : 0)
        case 36...39: delta = Int.random(in: -4...(-2))
        default: delta = 0
        }
        // Regular first-team football accelerates development of young players;
        // without it, prospects stall and their ceiling erodes. (Every young
        // player reaching his potential inflated ratings across the world.)
        if age <= 22 && appearances >= 20 { delta += 1 }
        // The training ground: elite facilities (4-5) give young players an
        // extra chance to improve; poor ones (1) hold them back.
        if age <= 23 {
            // Only below elite level, or every big club's academy turns
            // out superstars (85+ players nearly doubled in five seasons).
            if trainingLevel >= 4 && overall < 82 && Double.random(in: 0..<1) < Double(trainingLevel - 3) * 0.15 { delta += 1 }
            if trainingLevel <= 1 && delta > 0 && Double.random(in: 0..<1) < 0.4 { delta -= 1 }
        }
        if age <= 23 && appearances < 10 {
            if delta > 0 { delta = delta / 2 }
            potential = Swift.max(overall, potential - 1)
        }
        // Improving gets harder near the top of the game: growth halves above
        // 83 and is at most one point a season above 87. (Without this the
        // number of 85+ players grew by two-thirds in two seasons.)
        // A great season can still be worth two points at the very top.
        // From 82 a point a season at most (two after a great one): the
        // 85-89 band doubled in three seasons when growth only slowed at 83.
        if delta > 0 && overall >= 82 { delta = Swift.min(delta, great ? 2 : 1) }
        // Above 87 only an outstanding season moves a player up, and by one.
        if delta > 0 && overall >= 87 { delta = great ? 1 : 0 }
        // Growth can never exceed the player's ceiling.
        if delta > 0 { delta = Swift.min(delta, headroom) }

        overall = Swift.min(99, Swift.max(1, overall + delta))
        attributes.applySeasonalChange(delta: delta, age: age)
        if delta < 0 {
            // A declining player's ceiling falls with them.
            potential = Swift.max(overall, potential + delta)
        }
        potential = Swift.max(potential, overall)
        value = Player.calculateMarketValue(
            overall: overall,
            potential: potential,
            age: age,
            position: primaryPosition,
            female: isFemale
        )
    }

    /// A month on the training ground during the season. Players can gain a
    /// point in-season (young ones most, with room below their ceiling, in
    /// good form, at a club with good facilities) or, in poor form past
    /// their peak, lose one. Returns the change in overall.
    public mutating func applyMonthlyTraining(trainingLevel: Int) -> Int {
        guard injury == nil else { return 0 }
        let level = Double(max(1, min(5, trainingLevel)))
        let facilities = 0.4 + level * 0.2                     // 0.6 (level 1) to 1.4 (level 5)
        let recent = form.isEmpty ? 6.6 : form.reduce(0, +) / Double(form.count)
        let formFactor = recent >= 7.3 ? 1.6 : recent >= 6.8 ? 1.1 : recent >= 6.3 ? 0.85 : 0.6
        let base: Double
        switch age {
        // The training ground develops young players; by the late twenties
        // a player is what he is (monthly gains at 24-31 were worth two
        // points a season to an in-form star at an elite club).
        case ..<21: base = 0.22
        case 21...23: base = 0.15
        case 24...26: base = 0.04
        default: base = 0
        }
        var change = 0
        // More gains, fewer losses: training rewards work more than it punishes.
        // (From 82 up, improvement comes only in the summer review.)
        if potential > overall && overall < 82 && Double.random(in: 0..<1) < base * 1.4 * facilities * formFactor {
            change = 1
        } else if !form.isEmpty && recent < 5.8 && age >= 30 && Double.random(in: 0..<1) < 0.04 {
            change = -1
        }
        guard change != 0 else { return 0 }
        overall = Swift.min(99, Swift.max(1, overall + change))
        // (An age of 30 applies the shift alone, with no ageing effects.)
        attributes.applySeasonalChange(delta: change, age: 30)
        potential = Swift.max(potential, overall)
        value = Player.calculateMarketValue(overall: overall, potential: potential, age: age, position: primaryPosition,
                                            female: isFemale)
        return change
    }

    /// Probability that a player hangs up his boots this summer.
    public var retirementChance: Double {
        switch age {
        case ..<33: return 0
        case 33: return overall >= 75 ? 0.03 : 0.10
        case 34: return overall >= 75 ? 0.10 : 0.25
        case 35: return overall >= 75 ? 0.30 : 0.45
        case 36: return 0.65
        case 37: return 0.85
        default: return 1.0
        }
    }
}

// MARK: - Match rating

extension Player {
    /// How good the player is likely to be in the next match: the base
    /// rating adjusted for match fitness, sharpness, recent form and morale.
    public var matchRating: Int {
        var r = Double(overall)
        if matchFitness < 92 { r -= (92 - matchFitness) * 0.15 }
        r += (sharpness - 80) * 0.04
        let recent = form.suffix(3)
        if !recent.isEmpty {
            let avg = recent.reduce(0, +) / Double(recent.count)
            // Good form lifts a player more than bad form drags him down.
            let swing = (avg - 6.7) * 1.6
            r += swing >= 0 ? min(3, swing * 1.2) : max(-1.5, swing * 0.6)
        }
        switch morale {
        case .delighted: r += 1
        case .happy: r += 0.5
        case .content: break
        case .unhappy: r -= 1
        case .furious: r -= 2
        }
        return Int(max(Double(overall) - 10, min(Double(overall) + 5, r)).rounded())
    }
}
