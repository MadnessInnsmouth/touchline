//
//  PersonalityAndWeather.swift
//  Touchline
//
//  Two things that change matches. A player's personality comes from his
//  mental attributes: hotheads pick up cards, leaders lift a side that is
//  losing, big-game players step up in knockouts and derbies (and nervous
//  ones shrink). The weather on the day changes how the game is played:
//  rain makes a slippery ball and more mistakes, snow and wind cut the
//  chances, heat tires legs.
//

import Foundation

// MARK: - Personality

public enum Personality: String, Codable, CaseIterable {
    case hothead = "Hothead"
    case leader = "Leader"
    case bigGamePlayer = "Big-game player"
    case professional = "Model professional"
    case nervous = "Nervous"
    case balanced = "Balanced"

    public var effect: String {
        switch self {
        case .hothead: return "Picks up more yellow and red cards."
        case .leader: return "Lifts his team-mates when they're behind."
        case .bigGamePlayer: return "Raises his game in knockouts, finals and derbies."
        case .professional: return "Tires more slowly and keeps his discipline."
        case .nervous: return "Can freeze in the biggest games."
        case .balanced: return "Nothing out of the ordinary."
        }
    }

    /// How likely a foul of his is to be a booking.
    var cardFactor: Double {
        switch self {
        case .hothead: return 1.6
        case .professional: return 0.8
        default: return 1.0
        }
    }

    /// His level in a big match (knockout tie or derby).
    var bigMatchFactor: Double {
        switch self {
        case .bigGamePlayer: return 1.03
        case .nervous: return 0.97
        default: return 1.0
        }
    }

    /// How fast his legs go.
    var fatigueFactor: Double { self == .professional ? 0.9 : 1.0 }
}

extension Player {
    /// Read from his mental attributes, so it never needs saving.
    public var personality: Personality {
        let a = attributes
        if a.aggression >= 75 && a.composure < 60 { return .hothead }
        if a.leadership >= 78 { return .leader }
        if a.composure >= 80 && a.decisions >= 75 { return .bigGamePlayer }
        if a.workRate >= 80 && a.teamwork >= 75 && a.aggression < 65 { return .professional }
        if a.composure < 48 { return .nervous }
        return .balanced
    }
}

// MARK: - Weather

public enum MatchWeather: String, Codable, CaseIterable {
    case clear, cloudy, rain, heavyRain, snow, wind, heat

    public var description: String {
        switch self {
        case .clear: return "clear skies"
        case .cloudy: return "grey and overcast"
        case .rain: return "steady rain"
        case .heavyRain: return "torrential rain"
        case .snow: return "snow falling"
        case .wind: return "a strong, swirling wind"
        case .heat: return "baking heat"
        }
    }

    /// A line for kick-off.
    public var kickOffLine: String {
        switch self {
        case .clear: return "Perfect conditions for football."
        case .cloudy: return "Grey skies overhead, but a good surface."
        case .rain: return "It's raining, and the ball will skid off the wet surface."
        case .heavyRain: return "The rain is torrential. Expect slips, mistakes and a heavy pitch."
        case .snow: return "Snow is falling and the orange ball is out. This could be a lottery."
        case .wind: return "A swirling wind will make long balls and crosses hard to judge."
        case .heat: return "It's baking hot. Legs will tire quickly out there."
        }
    }

    /// Chances created (snow, wind and a heavy pitch cut them).
    var shotFactor: Double {
        switch self {
        case .heavyRain: return 0.92
        case .snow: return 0.85
        case .wind: return 0.93
        default: return 1.0
        }
    }

    /// Fouls (slips and mistimed tackles on a wet pitch).
    var foulFactor: Double {
        switch self {
        case .rain: return 1.08
        case .heavyRain: return 1.18
        case .snow: return 1.12
        default: return 1.0
        }
    }

    /// How hard it is for keepers (a skidding, slippery ball).
    var keeperErrorFactor: Double {
        switch self {
        case .rain: return 1.06
        case .heavyRain: return 1.12
        case .snow: return 1.08
        default: return 1.0
        }
    }

    /// How fast legs tire.
    var fatigueFactor: Double {
        switch self {
        case .heat: return 1.3
        case .heavyRain, .snow: return 1.12
        default: return 1.0
        }
    }

    /// The weather for a match on `date` ("yyyy-MM-dd") in a country.
    /// With a fixture id the weather is the same every time it is asked for,
    /// so the match screen's sky matches what the engine plays in.
    static func forMatch(date: String, country: LeagueCountry?, fixtureId: UUID? = nil) -> MatchWeather {
        if let fixtureId {
            var rng = SeededGenerator(seed: UInt64(fixtureId.uuidString.hashValueStable))
            return pick(date: date, country: country, using: &rng)
        }
        var rng = SystemRandomNumberGenerator()
        return pick(date: date, country: country, using: &rng)
    }

    private static func pick<G: RandomNumberGenerator>(date: String, country: LeagueCountry?, using gen: inout G) -> MatchWeather {
        let month = Int(date.dropFirst(5).prefix(2)) ?? 9
        let winter = [11, 12, 1, 2].contains(month)
        let summer = [6, 7, 8].contains(month)
        let cold: Set<LeagueCountry> = [.norway, .sweden, .russia, .ukraine, .poland, .czechRepublic, .scotland, .denmark]
        let hot: Set<LeagueCountry> = [.spain, .portugal, .italy, .turkey, .greece, .mexico, .unitedStates]
        let roll = Double.random(in: 0..<1, using: &gen)
        if winter && cold.contains(country ?? .england) && roll < 0.18 { return .snow }
        if winter && roll < 0.05 { return .snow }
        if summer && hot.contains(country ?? .england) && roll < 0.35 { return .heat }
        let wetCountry = [LeagueCountry.england, .scotland, .netherlands, .belgium].contains(country ?? .england)
        let r = Double.random(in: 0..<1, using: &gen)
        if r < (wetCountry ? 0.07 : 0.04) { return .heavyRain }
        if r < (wetCountry ? 0.30 : 0.18) { return .rain }
        if r < 0.40 { return .wind }
        if r < 0.65 { return .cloudy }
        return .clear
    }
}
