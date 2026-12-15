//
//  Physique.swift
//  Touchline
//
//  What a player's height and weight do on the pitch. Taller players win
//  more headers and tall keepers cover more of the goal; heavier, stronger
//  builds hold their ground in duels but give away a little pace; very
//  light or very heavy frames pick up a few more knocks.
//

import Foundation

extension Player {

    /// Body mass index (weight in kg over height in metres squared).
    var bodyMassIndex: Double {
        let metres = Double(max(150, height)) / 100
        return Double(max(45, weight)) / (metres * metres)
    }

    /// Extra share of aerial ability from height: about +10% at 190 cm,
    /// −10% at 170 cm.
    var aerialBonus: Double {
        max(-0.15, min(0.18, Double(pitchHeight - 180) / 100))
    }

    /// Strength from build: a solid, heavy frame wins more physical duels.
    var physicalPresence: Double {
        let bulk = (bodyMassIndex - 23) * 0.025
        let frame = Double(pitchHeight - 180) * 0.002
        return max(-0.08, min(0.10, bulk + frame))
    }

    /// Pace from build: heavy or very tall players lose a little speed;
    /// short, light ones are a touch quicker off the mark.
    var paceFromBuild: Double {
        var factor = 1.0
        factor -= max(0, bodyMassIndex - 24.5) * 0.02
        factor -= max(0, Double(pitchHeight - 190)) * 0.004
        factor += max(0, Double(176 - pitchHeight)) * 0.002
        return max(0.9, min(1.04, factor))
    }

    /// A goalkeeper's reach: tall keepers save more, short ones fewer.
    var keeperReach: Double {
        max(-0.08, min(0.06, Double(pitchHeight - 188) * 0.006))
    }

    /// A few words on what his build means in a match.
    var buildSummary: String {
        var notes: [String] = []
        if primaryPosition == .GK {
            if keeperReach >= 0.03 { notes.append("Big reach in goal") }
            else if keeperReach <= -0.04 { notes.append("Short for a keeper") }
        } else {
            if aerialBonus >= 0.08 { notes.append("Dominant in the air") }
            else if aerialBonus <= -0.07 { notes.append("Struggles in the air") }
        }
        if physicalPresence >= 0.05 { notes.append("Physically powerful") }
        else if physicalPresence <= -0.04 { notes.append("Slight build") }
        if paceFromBuild >= 1.02 { notes.append("Nimble") }
        else if paceFromBuild <= 0.96 { notes.append("Heavy-footed") }
        return notes.isEmpty ? "Average build" : notes.joined(separator: " · ")
    }

    /// Injury risk from build: frames far from the norm get hurt a little more.
    var physiqueInjuryFactor: Double {
        let bmi = bodyMassIndex
        if bmi > 27 { return 1.0 + min(0.25, (bmi - 27) * 0.06) }
        if bmi < 20 { return 1.0 + min(0.2, (20 - bmi) * 0.06) }
        return 1.0
    }
}


extension Player {
    /// A believable height (cm) and weight (kg) for a generated player:
    /// keepers tallest; women footballers about 13 cm shorter on average.
    public static func randomBuild(position: Position, female: Bool) -> (height: Int, weight: Int) {
        let keeper = position == .GK
        if female {
            return keeper ? (Int.random(in: 172...185), Int.random(in: 63...76))
                          : (Int.random(in: 157...178), Int.random(in: 52...68))
        }
        return keeper ? (Int.random(in: 185...196), Int.random(in: 78...92))
                      : (Int.random(in: 170...190), Int.random(in: 64...84))
    }
}
