//
//  NationalTeam.swift
//  Touchline
//
//  National teams available for international management. Squads are assembled
//  from real club players grouped by nationality, enriched with Transfermarkt
//  national-team metadata (confederation, FIFA ranking, coach).
//

import Foundation

// MARK: - Confederation

public enum Confederation: String, Codable, CaseIterable, Identifiable, Hashable {
    case uefa = "UEFA"
    case conmebol = "CONMEBOL"
    case caf = "CAF"
    case afc = "AFC"
    case concacaf = "CONCACAF"
    case ofc = "OFC"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .uefa: return "Europe (UEFA)"
        case .conmebol: return "South America (CONMEBOL)"
        case .caf: return "Africa (CAF)"
        case .afc: return "Asia (AFC)"
        case .concacaf: return "North & Central America (CONCACAF)"
        case .ofc: return "Oceania (OFC)"
        }
    }

    /// The confederation a nation plays in, for national-team data that does
    /// not say (the bundled file leaves most African and Asian nations blank).
    public static func of(nation name: String) -> Confederation? {
        let key = NationalTeam.normalisedNation(name)
        if Self.cafNations.contains(key) { return .caf }
        if Self.afcNations.contains(key) { return .afc }
        if Self.concacafNations.contains(key) { return .concacaf }
        if Self.conmebolNations.contains(key) { return .conmebol }
        if Self.ofcNations.contains(key) { return .ofc }
        return nil
    }

    private static let cafNations: Set<String> = Set([
        "morocco", "senegal", "nigeria", "algeria", "tunisia", "south africa", "ghana", "angola",
        "burkina faso", "cameroon", "cape verde", "congo", "cote d'ivoire", "dr congo", "guinea",
        "guinea-bissau", "mali", "gambia", "egypt", "kenya", "gabon", "zimbabwe", "uganda",
        "sierra leone", "zambia", "benin", "togo", "equatorial guinea", "libya", "sudan", "madagascar",
        "mozambique", "namibia", "tanzania", "comoros", "mauritania"
    ])
    private static let afcNations: Set<String> = Set([
        "japan", "south korea", "australia", "iraq", "saudi arabia", "syria", "iran", "qatar",
        "united arab emirates", "uzbekistan", "jordan", "oman", "china", "indonesia", "bahrain",
        "thailand", "vietnam", "kuwait", "lebanon", "palestine", "india", "kyrgyzstan", "tajikistan"
    ])
    private static let concacafNations: Set<String> = Set([
        "mexico", "united states", "canada", "panama", "costa rica", "jamaica", "curacao", "haiti",
        "suriname", "honduras", "el salvador", "guatemala", "trinidad and tobago", "martinique",
        "guadeloupe", "nicaragua", "cuba", "dominican republic"
    ])
    private static let conmebolNations: Set<String> = Set([
        "argentina", "brazil", "colombia", "uruguay", "ecuador", "paraguay", "venezuela", "chile",
        "peru", "bolivia"
    ])
    private static let ofcNations: Set<String> = Set(["new zealand", "fiji", "new caledonia", "tahiti", "papua new guinea", "solomon islands"])

    /// Regional championship staged by this confederation, if any.
    public var regionalTournament: InternationalTournament.Kind? {
        switch self {
        case .uefa: return .euro
        case .conmebol: return .copaAmerica
        case .caf: return .africaCupOfNations
        case .afc: return .asianCup
        case .concacaf, .ofc: return nil
        }
    }
}

// MARK: - National team

public struct NationalTeam: Codable, Identifiable, Hashable {
    public var id: String
    public var name: String
    public var countryCode: String?
    public var confederation: Confederation
    public var fifaRanking: Int?
    public var coach: String?
    public var players: [Player]

    public init(
        id: String,
        name: String,
        countryCode: String? = nil,
        confederation: Confederation,
        fifaRanking: Int? = nil,
        coach: String? = nil,
        players: [Player] = []
    ) {
        self.id = id
        self.name = name
        self.countryCode = countryCode
        self.confederation = confederation
        self.fifaRanking = fifaRanking
        self.coach = coach
        self.players = players
    }

    /// A nationality as a lookup key: lower case, without accents, with the
    /// usual alternative names folded together ("Türkiye" and "Turkey",
    /// "Korea, South" and "South Korea", "Republic of Ireland" and "Ireland").
    public static func normalisedNation(_ name: String) -> String {
        let plain = name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()
            .trimmingCharacters(in: .whitespaces)
        return nationAliases[plain] ?? plain
    }

    private static let nationAliases: [String: String] = [
        "turkiye": "turkey",
        "korea, south": "south korea",
        "korea republic": "south korea",
        "republic of korea": "south korea",
        "republic of ireland": "ireland",
        "ivory coast": "cote d'ivoire",
        "cote divoire": "cote d'ivoire",
        "bosnia and herzegovina": "bosnia-herzegovina",
        "the gambia": "gambia",
        "usa": "united states",
        "united states of america": "united states",
        "czechia": "czech republic",
        "congo dr": "dr congo",
        "democratic republic of the congo": "dr congo",
        "cabo verde": "cape verde",
        "north macedonia": "north macedonia",
        "macedonia": "north macedonia",
        "ir iran": "iran",
        "korea dpr": "north korea"
    ]

    /// Best eleven by overall rating (used to score matches).
    public var bestEleven: [Player] {
        Array(players.sorted { $0.overall > $1.overall }.prefix(11))
    }

    /// Mean overall of the best eleven.
    public var strength: Double {
        let xi = bestEleven
        guard !xi.isEmpty else { return 55 }
        return Double(xi.map { $0.overall }.reduce(0, +)) / Double(xi.count)
    }
}

// MARK: - Raw loader DTOs

public struct RawNationalTeamData: Codable {
    public let id: String
    public let name: String
    public let countryCode: String?
    public let confederation: String?
    public let fifaRanking: Int?
    public let coach: String?
    public let players: [RawNationalPlayerData]
}

public struct RawNationalPlayerData: Codable {
    public let firstName: String
    public let lastName: String
    public let nationality: String
    public let age: Int
    public let positions: [String]
    public let overall: Int
    public let potential: Int
    public let preferredFoot: String?
}

public struct RawNationalTeamFile: Codable {
    public let teams: [RawNationalTeamData]
}
