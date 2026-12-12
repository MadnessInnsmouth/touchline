//
//  CommentaryEvenMore.swift
//  Touchline
//
//  A third helping of lines for the moments that come round most often in a
//  match: chances, saves, misses, fouls, cards, corners, offsides, goals and
//  the mood of the ground.
//

import Foundation

enum EvenMoreLines {

    static func chance(shooter: Player, assister: Player?, club: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName, c = club.name
        let a = assister?.lastName ?? "a team-mate"
        return [
            "\(c) work it wide, and the ball comes back in to \(s).",
            "\(l) peels off the back of his marker. He's found a yard of space.",
            "Quick feet from \(s) on the edge of the area. Can he get a shot away?",
            "\(a) threads a pass through the eye of a needle for \(l).",
            "\(s) wins a header in the box and it drops kindly for him.",
            "A neat triangle between \(a) and \(l) opens the door.",
            "\(c) are queueing up in the box. \(s) gets there first.",
            "\(s) collects a clearance on the volley and shapes to shoot.",
            "\(l) is played in behind. The offside flag stays down!",
            "\(c) recycle the ball and \(s) arrives late into the box.",
            "Lovely turn from \(s) to make room for himself.",
            "\(a)'s free kick is half cleared, straight to \(l)."
        ]
    }

    static func bigSave(keeper: Player, shooter: Player, keeperClub: Club) -> [String] {
        let k = keeper.fullName, kl = keeper.lastName, s = shooter.lastName
        return [
            "How has \(kl) kept that out? \(s) hit it perfectly, and the keeper pulled off a miracle.",
            "\(k) stretches every sinew to turn \(s)'s shot onto the post!",
            "A world-class stop from \(kl)! \(s) is staring at the sky.",
            "\(kl) is a wall today. Another huge save, this time from \(s).",
            "\(k) changes direction in mid-air to beat away the deflected shot!",
            "One-on-one with \(s), and \(kl) wins the battle. Brilliant goalkeeping."
        ]
    }

    static func goodSave(keeper: Player, shooter: Player) -> [String] {
        let kl = keeper.lastName, s = shooter.lastName
        return [
            "\(kl) beats it away and the danger is cleared.",
            "Strong save from \(kl), low to his right.",
            "\(s) forces \(kl) into a smart stop at his near post.",
            "\(kl) gets his body behind it. Well kept out.",
            "\(kl) palms it wide for a corner."
        ]
    }

    static func routineSave(keeper: Player, shooter: Player) -> [String] {
        let kl = keeper.lastName, s = shooter.lastName
        return [
            "Easy for \(kl). \(s) didn't trouble him.",
            "\(kl) holds on to a soft effort from \(s).",
            "Too close to \(kl), who catches it on his chest."
        ]
    }

    static func bigMiss(shooter: Player, club: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName
        return [
            "\(s) has to score! He doesn't. It's over the bar from four yards.",
            "Unbelievable. \(l) contrives to miss with the goal at his mercy.",
            "\(s) is through, rounds the keeper... and hits the post from an angle he should score from.",
            "The \(club.name) bench are on their feet, then back in their seats. \(l) has missed a sitter.",
            "\(s) will want to watch that one back. Then never again."
        ]
    }

    static func woodwork(shooter: Player) -> [String] {
        let l = shooter.lastName
        return [
            "Clang! \(l)'s shot smacks the crossbar.",
            "Agonisingly close: \(l) hits the inside of the post and it rolls along the line.",
            "The frame of the goal saves the keeper again! \(l) is cursing his luck."
        ]
    }

    static func decentMiss(shooter: Player, club: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName
        return [
            "\(s) curls it inches wide. The fans thought it was in.",
            "\(l) drags his shot just past the far post.",
            "A fierce strike from \(s) that skims the top of the bar.",
            "Close! \(l)'s volley flies just over."
        ]
    }

    static func poorMiss(shooter: Player, club: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName
        return [
            "\(s) leans back and launches it into orbit.",
            "That one's heading for the car park. Poor from \(l).",
            "\(s) gets his angles wrong and it goes out for a throw-in. Ouch."
        ]
    }

    static func blocked(shooter: Player, club: Club, defending: Club) -> [String] {
        let l = shooter.lastName, d = defending.name
        return [
            "\(d) defend with their lives. \(l)'s shot is smothered.",
            "\(l) shoots, and a defender sticks out a boot.",
            "Brave block from \(d)! That one was heading for the corner."
        ]
    }

    static func foul(player: Player, victim: Player?, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName
        let v = victim?.lastName ?? "his opponent"
        return [
            "\(p) bundles \(v) over from behind.",
            "\(l) catches \(v) with a trailing leg.",
            "\(p) goes to ground and takes \(v) with him. Free kick.",
            "A body check from \(l) stops \(v) in his tracks.",
            "\(p) pulls \(v) back by the arm. The referee spots it.",
            "\(l) and \(v) tangle, and the whistle goes against \(l).",
            "\(p) gets the ball, but goes through \(v) to get it. Foul.",
            "Frustration from \(l), who kicks out at \(v)."
        ]
    }

    static func yellow(player: Player, victim: Player?, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName
        let v = victim?.lastName ?? "his man"
        return [
            "\(p) is booked for a cynical trip on \(v).",
            "\(l) protests his innocence, but it's a yellow card.",
            "Yellow card. \(p) went in with his studs showing.",
            "\(l) is cautioned for stopping a promising \(v) break.",
            "\(p)'s name goes in the book after a reckless tackle."
        ]
    }

    static func knock(player: Player, club: Club) -> [String] {
        let l = player.lastName
        return [
            "\(l) is down after a collision. The game is stopped.",
            "\(l) has taken a boot to the shin and is hopping in pain.",
            "\(l) needs a minute on the touchline before he can come back on."
        ]
    }

    static func assistPraise(assister: Player, scorer: Player) -> [String] {
        let al = assister.lastName, s = scorer.lastName
        return [
            "And what a pass it was from \(al).",
            "\(al) with the vision; \(s) with the finish.",
            "\(al)'s ball cut through the defence like a knife.",
            "Credit to \(al) for a pass that took the whole defence out."
        ]
    }

    static func celebration(scorer: Player, club: Club) -> [String] {
        let l = scorer.lastName
        return [
            "\(l) slides on his knees towards the corner flag.",
            "\(l) is engulfed by delirious team-mates.",
            "\(l) cups his hands to his ears and soaks up the noise.",
            "\(l) jumps on the advertising hoardings to celebrate with the fans.",
            "\(l) pumps his fists and lets out a huge roar."
        ]
    }

    static func offside(attacker: Player, club: Club) -> [String] {
        let l = attacker.lastName
        return [
            "Offside against \(l). A tight one, but the right decision.",
            "\(l) was too eager there. The flag goes up.",
            "The linesman raises his flag: \(l) strayed beyond the last defender."
        ]
    }

    static func cornerCleared(taker: Player, defending: Club) -> [String] {
        let t = taker.lastName, d = defending.name
        return [
            "\(t)'s corner is cleared, but only as far as the edge of the box.",
            "\(d)'s zonal marking holds firm from \(t)'s corner.",
            "\(t) floats it to the back post, but it's headed behind for another corner.",
            "The corner from \(t) is too long and goes out of play."
        ]
    }

    static func atmosphereExtra(home: Club, away: Club, minute: Int, homeGoals: Int, awayGoals: Int) -> [String] {
        let h = home.name, a = away.name
        if minute <= 20 {
            return [
                "Fast and furious start to this one.",
                "\(h) want to impose themselves early.",
                "\(a) have brought a big following, and they're making plenty of noise."
            ]
        }
        if minute >= 75 {
            return [
                "The tension inside the ground is unbearable.",
                "The fourth official is getting ready with the board.",
                "Every touch is being greeted with roars and groans.",
                "Players are going down with cramp all over the pitch."
            ]
        }
        return [
            "\(h) knock it around at the back, waiting for an opening.",
            "\(a) are content to defend deep and frustrate.",
            "A long spell without a clear chance for either side.",
            "The pace has dropped. Both teams are catching their breath.",
            "Some lovely interplay in midfield from \(h)."
        ]
    }
}
