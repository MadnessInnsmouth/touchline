//
//  SecondaryPositions.swift
//  Touchline
//
//  Most footballers can play more than one role: a right-back who can do a
//  job at wing-back, a holding midfielder who can drop into centre-back. A
//  player with only his main position is given the neighbouring roles his
//  attributes genuinely suit (no more than two).
//
//  They matter on the pitch: in a listed position a player keeps almost all
//  of his ability (98.5%), against 95% in a merely neighbouring role and
//  86–92% further away, and the auto-picker prefers him there.
//

import Foundation

extension Position {
    /// Roles next to this one on the pitch.
    var neighbouringRoles: [Position] {
        switch self {
        case .GK: return []
        case .CB: return [.CDM, .LB, .RB]
        case .LB: return [.LWB, .CB, .LM]
        case .RB: return [.RWB, .CB, .RM]
        case .LWB: return [.LB, .LM]
        case .RWB: return [.RB, .RM]
        case .CDM: return [.CM, .CB]
        case .CM: return [.CDM, .CAM]
        case .CAM: return [.CM, .CF, .LW, .RW]
        case .LM: return [.LW, .LWB, .CM]
        case .RM: return [.RW, .RWB, .CM]
        case .LW: return [.LM, .ST, .RW]
        case .RW: return [.RM, .ST, .LW]
        case .CF: return [.ST, .CAM]
        case .ST: return [.CF, .LW, .RW]
        }
    }
}

extension Player {
    /// The neighbouring roles his attributes suit: within four points of his
    /// rating in his main position, best first, at most two.
    var suitableSecondaryPositions: [Position] {
        let primary = primaryPosition
        guard primary != .GK else { return [] }
        let home = attributes.calculateOverall(for: primary)
        return primary.neighbouringRoles
            .map { ($0, attributes.calculateOverall(for: $0)) }
            .filter { $0.1 >= home - 4 }
            .sorted { $0.1 > $1.1 }
            .prefix(2)
            .map(\.0)
    }

    /// Adds secondary positions to a player who only has his main one.
    /// Deterministic, so running it again changes nothing.
    mutating func addSecondaryPositionsIfMissing() {
        guard positions.count <= 1 else { return }
        let extra = suitableSecondaryPositions.filter { !positions.contains($0) }
        if !extra.isEmpty { positions += extra }
    }
}

extension GameState {
    /// Gives every one-position player the secondary roles he suits (new
    /// worlds, older saves, youth intakes and new signings alike).
    func assignSecondaryPositions() {
        for c in clubs.indices {
            for p in clubs[c].players.indices where clubs[c].players[p].positions.count <= 1 {
                clubs[c].players[p].addSecondaryPositionsIfMissing()
            }
        }
    }
}
