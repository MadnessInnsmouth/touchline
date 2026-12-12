//
//  PlayStyle.swift
//  Touchline
//
//  Named ways of playing: each sets mentality, pressing, tempo, width and
//  passing together. None is better than another in a vacuum; the match
//  engine rewards the one that suits the players and the opponent.
//

import Foundation

public enum PlayStyle: String, Codable, CaseIterable, Identifiable, Hashable {
    case balanced
    case tikiTaka
    case gegenpress
    case counterAttack
    case wingPlay
    case routeOne
    case parkTheBus

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .balanced: return "Balanced"
        case .tikiTaka: return "Tiki-Taka"
        case .gegenpress: return "Gegenpress"
        case .counterAttack: return "Counter-Attack"
        case .wingPlay: return "Wing Play"
        case .routeOne: return "Route One"
        case .parkTheBus: return "Park the Bus"
        }
    }

    /// One line on how the side plays.
    public var summary: String {
        switch self {
        case .balanced: return "No extremes. A safe default while you learn what your squad is good at."
        case .tikiTaka: return "Keep the ball with short passes, win it back quickly and wait for the opening."
        case .gegenpress: return "Hunt the ball high up the pitch and attack at speed the moment you win it."
        case .counterAttack: return "Sit deep, let them have the ball, then hit the space behind with quick forwards."
        case .wingPlay: return "Stretch the pitch, get the full-backs and wingers crossing for the strikers."
        case .routeOne: return "Go long early to a big centre-forward and play off the knock-downs."
        case .parkTheBus: return "Everyone behind the ball, narrow and deep. Built to protect a point or a lead."
        }
    }

    /// The players the style needs, in plain words.
    public var needs: String {
        switch self {
        case .balanced: return "Works with any squad."
        case .tikiTaka: return "Technical players: passing, first touch, composure and vision."
        case .gegenpress: return "Fit, hard-working players: stamina, work rate, pace and aggression. Tires the squad."
        case .counterAttack: return "Quick forwards and an organised back line."
        case .wingPlay: return "Good crossers out wide and strikers who win headers."
        case .routeOne: return "A tall, strong striker who beats centre-backs in the air."
        case .parkTheBus: return "Disciplined defenders who hold position and mark well."
        }
    }

    /// When it tends to work best.
    public var bestAgainst: String {
        switch self {
        case .balanced: return "Any opponent."
        case .tikiTaka: return "Sides that sit off you. Risky against a strong press."
        case .gegenpress: return "Teams that try to play out from the back without the technique for it."
        case .counterAttack: return "Stronger sides who push up and leave space behind."
        case .wingPlay: return "Narrow defences with weak centre-backs in the air."
        case .routeOne: return "High-pressing sides, and centre-backs who struggle in the air."
        case .parkTheBus: return "Much stronger opponents, or seeing out a lead."
        }
    }

    public var iconName: String {
        switch self {
        case .balanced: return "scalemass"
        case .tikiTaka: return "point.3.connected.trianglepath.dotted"
        case .gegenpress: return "bolt.fill"
        case .counterAttack: return "hare.fill"
        case .wingPlay: return "arrow.left.and.right"
        case .routeOne: return "arrow.up.forward"
        case .parkTheBus: return "shield.fill"
        }
    }

    public var mentality: Mentality {
        switch self {
        case .balanced, .tikiTaka, .routeOne: return .balanced
        case .gegenpress, .wingPlay: return .attacking
        case .counterAttack: return .cautious
        case .parkTheBus: return .defensive
        }
    }

    public var pressing: PressingIntensity {
        switch self {
        case .balanced, .wingPlay, .routeOne: return .medium
        case .tikiTaka, .gegenpress: return .high
        case .counterAttack, .parkTheBus: return .low
        }
    }

    public var tempo: Tempo {
        switch self {
        case .balanced, .wingPlay: return .normal
        case .tikiTaka, .parkTheBus: return .slow
        case .gegenpress, .counterAttack, .routeOne: return .fast
        }
    }

    public var width: Width {
        switch self {
        case .balanced, .tikiTaka, .gegenpress, .counterAttack, .routeOne: return .normal
        case .wingPlay: return .wide
        case .parkTheBus: return .narrow
        }
    }

    public var passingStyle: PassingStyle {
        switch self {
        case .balanced, .gegenpress, .wingPlay: return .mixed
        case .tikiTaka: return .short
        case .counterAttack: return .direct
        case .routeOne, .parkTheBus: return .long
        }
    }

    /// Sets the five team instructions; the formation and the eleven stay.
    public func apply(to tactics: inout Tactics) {
        tactics.mentality = mentality
        tactics.pressing = pressing
        tactics.tempo = tempo
        tactics.width = width
        tactics.passingStyle = passingStyle
    }

    /// The named style these instructions add up to, if any.
    public static func matching(_ tactics: Tactics) -> PlayStyle? {
        allCases.first {
            $0.mentality == tactics.mentality && $0.pressing == tactics.pressing && $0.tempo == tactics.tempo
                && $0.width == tactics.width && $0.passingStyle == tactics.passingStyle
        }
    }

    /// A club's favoured way of playing, fixed for the club so the league
    /// has a mix of styles. Big clubs lean towards dominating the ball;
    /// small ones towards defending and countering.
    public static func philosophy(of club: Club) -> PlayStyle {
        var hash: UInt64 = 1469598103934665603
        for byte in club.name.utf8 { hash = (hash ^ UInt64(byte)) &* 1099511628211 }
        let leaning: [PlayStyle]
        switch club.reputation {
        case 80...: leaning = [.tikiTaka, .gegenpress, .balanced, .wingPlay]
        case 62..<80: leaning = [.balanced, .gegenpress, .wingPlay, .counterAttack, .tikiTaka]
        default: leaning = [.counterAttack, .routeOne, .wingPlay, .balanced, .parkTheBus]
        }
        return leaning[Int(hash % UInt64(leaning.count))]
    }
}

/// How well a style suits a squad against an opponent.
public enum StyleSuitability: Int, Comparable {
    case poor, risky, fair, good, ideal

    public static func < (lhs: StyleSuitability, rhs: StyleSuitability) -> Bool { lhs.rawValue < rhs.rawValue }

    /// From the projected change in goal difference per match against the
    /// balanced approach.
    public init(goalDifferenceGain gain: Double) {
        switch gain {
        case 0.12...: self = .ideal
        case 0.04..<0.12: self = .good
        case -0.04..<0.04: self = .fair
        case -0.12 ..< -0.04: self = .risky
        default: self = .poor
        }
    }

    public var displayName: String {
        switch self {
        case .poor: return "Poor fit"
        case .risky: return "Risky"
        case .fair: return "Fair fit"
        case .good: return "Good fit"
        case .ideal: return "Ideal"
        }
    }
}
