//
//  CommentaryMore.swift
//  Touchline
//
//  Many more lines for every moment of a match, plus the penalty shootout.
//  Each pool here is added to the matching pool in CommentaryLines, so the
//  same line comes round far less often.
//

import Foundation

enum MoreLines {

    // MARK: - Chances

    static func chance(shooter: Player, assister: Player?, club: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName, c = club.name
        let a = assister?.fullName ?? "a team-mate"
        return [
            "\(c) break with pace, and \(s) gets a sight of goal.",
            "\(a) slides it through, and \(l) is in on the angle.",
            "Space opens up for \(s) on the edge of the box.",
            "\(s) drifts between the lines, picks up the ball, and turns.",
            "A one-two with \(a) puts \(l) into the area.",
            "\(c) win the ball high up the pitch, and \(s) pounces.",
            "\(s) cuts in from the flank onto his stronger foot.",
            "The cross is deflected into the path of \(s).",
            "\(a) chips it over the top, and \(l) chases it down.",
            "\(s) holds off his marker and makes room for a shot.",
            "Patient build-up from \(c), and it ends with \(l) in shooting range.",
            "\(s) is unmarked at the back post. Big chance!",
            "A loose pass in midfield, and \(s) is away.",
            "\(l) shapes to shoot from distance.",
            "\(a) beats his man and cuts it back for \(s)."
        ]
    }

    // MARK: - Saves

    static func bigSave(keeper: Player, shooter: Player, keeperClub: Club) -> [String] {
        let k = keeper.fullName, kl = keeper.lastName, s = shooter.lastName
        return [
            "Unbelievable from \(k)! He flings himself across goal to tip \(s)'s shot round the post.",
            "\(kl) stands up big and blocks with his chest from point-blank range.",
            "What a reaction save from \(k)! \(s) can't believe it.",
            "\(kl) gets down sharply to his left and claws it off the line.",
            "Double save from \(k)! First from \(s), then from the rebound.",
            "\(k) spreads himself and \(s)'s shot hits him and flies over.",
            "Fingertips! \(kl) just gets enough on it to push it onto the bar.",
            "\(s) had picked his spot, but \(k) was equal to it. Superb goalkeeping.",
            "\(kl) comes off his line in a flash and smothers it at \(s)'s feet.",
            "\(keeperClub.name)'s fans are chanting \(kl)'s name after that stop."
        ]
    }

    static func goodSave(keeper: Player, shooter: Player) -> [String] {
        let k = keeper.fullName, kl = keeper.lastName, s = shooter.lastName
        return [
            "Good stop from \(k), parrying \(s)'s effort away from danger.",
            "\(kl) gets down well to turn it behind for a corner.",
            "\(s) tests \(k), who holds it at the second attempt.",
            "Firm hands from \(kl) to keep out a stinging drive.",
            "\(k) reads it early and makes a comfortable-looking save look easy.",
            "\(kl) tips \(s)'s curler over the bar.",
            "A strong wrist from \(k) to keep that out.",
            "\(s) hit it well, but \(kl) was well positioned."
        ]
    }

    static func routineSave(keeper: Player, shooter: Player) -> [String] {
        let k = keeper.lastName, s = shooter.lastName
        return [
            "\(s)'s shot lacks power, and \(k) gathers.",
            "Straight at \(k). No trouble at all.",
            "\(k) watches it all the way into his gloves.",
            "A tame effort from \(s), easily claimed.",
            "\(k) collects and looks to start a counter.",
            "\(s) scuffs it, and \(k) bends down to pick it up.",
            "Comfortable for \(k), who takes the pace off it and holds on."
        ]
    }

    // MARK: - Misses

    static func bigMiss(shooter: Player, club: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName
        return [
            "How has \(s) missed that? Six yards out with the goal gaping!",
            "\(l) has his head in his hands. That was the chance of the match.",
            "\(s) skies it from close range. The \(club.name) fans can't watch.",
            "Open goal... and \(l) puts it wide! Incredible.",
            "\(s) tries to place it and somehow drags it past the post.",
            "The keeper was beaten, the goal was empty, and \(l) hit the side netting.",
            "\(s) gets under it and blazes over from the penalty spot.",
            "A miss \(l) will see in his sleep tonight.",
            "\(s) takes one touch too many and the chance is gone.",
            "\(l) stretches but can't make contact. The ball rolls agonisingly wide."
        ]
    }

    static func woodwork(shooter: Player) -> [String] {
        let s = shooter.fullName, l = shooter.lastName
        return [
            "Off the post! \(s) is inches away.",
            "\(l) rattles the crossbar! The whole goal shakes.",
            "It hits the inside of the post and bounces out! So unlucky for \(s).",
            "The bar denies \(l)! What a strike that was.",
            "Woodwork again! \(s) can't believe his luck.",
            "\(l)'s header thuds against the upright and is scrambled away.",
            "Post and out! \(s) was a whisker from a wonder goal."
        ]
    }

    static func decentMiss(shooter: Player, club: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName
        return [
            "\(s) curls it just past the far post.",
            "Close from \(l)! It whistles past the angle of post and bar.",
            "\(s)'s header drifts just wide.",
            "\(l) goes for power and it flies a yard over.",
            "Not far away from \(s). \(club.name) are knocking on the door.",
            "\(l) side-foots it narrowly wide of the target.",
            "A good effort from \(s), but it's the wrong side of the post."
        ]
    }

    static func poorMiss(shooter: Player, club: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName
        return [
            "\(s) snatches at it and slices it into the stand.",
            "Wild from \(l). That's nearer the corner flag than the goal.",
            "\(s) shoots from 35 yards. Ambitious, and nowhere near.",
            "\(l)'s effort trickles wide. Very tame.",
            "\(s) should have passed. The shot goes well over.",
            "That one is still going up. Poor from \(l).",
            "\(club.name)'s fans groan as \(s)'s shot balloons over."
        ]
    }

    static func blocked(shooter: Player, club: Club, defending: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName, d = defending.name
        return [
            "\(s)'s shot is charged down by a brave \(d) defender.",
            "Blocked! \(d) throw bodies in front of \(l)'s effort.",
            "\(l) shoots, but it cannons off a defender and away.",
            "A last-ditch block denies \(s).",
            "\(d) get a leg in the way of \(l)'s goalbound shot.",
            "\(s) can't find a way through the forest of \(d) legs.",
            "\(l)'s shot is blocked on the line!"
        ]
    }

    static func freeKickSaved(taker: Player) -> [String] {
        let t = taker.fullName, l = taker.lastName
        return [
            "\(t) bends the free kick over the wall, but the keeper tips it over.",
            "\(l)'s free kick is heading for the top corner until the keeper flies across.",
            "\(t) drives the free kick low, and the keeper gets down to save.",
            "The free kick from \(l) clips the wall and the keeper gathers.",
            "\(t) goes for the near post, and the keeper is there.",
            "\(l)'s free kick dips just too late and the keeper holds on.",
            "\(t) whips it over the wall; a good save keeps it out."
        ]
    }

    // MARK: - Fouls and cards

    static func foul(player: Player, victim: Player?, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName
        let v = victim?.lastName ?? "his man"
        return [
            "\(p) clips the heels of \(v). Free kick.",
            "\(l) goes through the back of \(v), and the referee blows.",
            "A cynical tug on \(v)'s shirt from \(p).",
            "\(p) leaves a bit on \(v). The crowd want a card.",
            "\(l) is penalised for climbing on \(v) at a header.",
            "Clumsy from \(p), who mistimes the tackle on \(v).",
            "\(p) holds back \(v) as he tries to break away.",
            "\(l) catches \(v) late, and \(v) is down holding his ankle.",
            "The referee gives a foul against \(p) for a push in the back.",
            "\(l) blocks \(v)'s run. Obstruction, says the referee."
        ]
    }

    static func yellow(player: Player, victim: Player?, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName
        let v = victim?.lastName ?? "his opponent"
        return [
            "\(p) goes into the book for a reckless lunge on \(v).",
            "Yellow card for \(l), who pulls down \(v) to stop a counter.",
            "The referee has had enough of \(p). Booked.",
            "\(l) is cautioned for dissent after arguing the decision.",
            "A late challenge on \(v) earns \(p) a yellow card.",
            "\(l) takes one for the team, and the referee shows yellow.",
            "\(p) is booked for kicking the ball away.",
            "Persistent fouling catches up with \(l). Yellow card.",
            "\(p) dives in on \(v) and gets the yellow he deserved."
        ]
    }

    static func straightRed(player: Player, victim: Player?, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName
        let v = victim?.lastName ?? "his opponent"
        return [
            "RED CARD! \(p) goes in two-footed on \(v) and is sent off.",
            "\(l) is off! A last-man foul on \(v) denies a clear goalscoring chance.",
            "Straight red for \(p)! That was a horror tackle on \(v).",
            "\(club.name) are down to ten. \(l) lashes out and the referee had a clear view.",
            "\(p) sees red for violent conduct. Madness.",
            "The referee reaches into his pocket and it's red! \(l) can't believe it, but he can have no complaints."
        ]
    }

    static func secondYellow(player: Player, victim: Player?, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName
        let v = victim?.lastName ?? "his man"
        return [
            "Second yellow for \(p)! He clips \(v) and that's an early bath.",
            "\(l) was walking a tightrope, and he's fallen off it. Sent off.",
            "\(p) is off! A second booking, and \(club.name) are down to ten.",
            "Two yellows make a red, and \(l) trudges off.",
            "The booked \(p) dives in on \(v). What was he thinking? Off he goes.",
            "\(l) goes for a second time. His manager is furious."
        ]
    }

    static func timeWasting(player: Player, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName
        return [
            "\(p) takes an age over the throw-in and is booked for time-wasting.",
            "\(l) walks off at a snail's pace when substituted. The referee books him.",
            "The keeper \(l) is booked for taking too long over a goal kick.",
            "\(p) is shown a yellow for delaying the restart.",
            "The crowd whistle as \(l) hangs onto the ball. Booked."
        ]
    }

    // MARK: - Knocks and injuries

    static func knock(player: Player, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName
        return [
            "\(p) needs treatment after a heavy challenge.",
            "\(l) is down clutching his thigh. The physio is on.",
            "A clash of heads, and \(p) is slow to get up.",
            "\(l) jars his knee landing awkwardly, but gets back to his feet.",
            "\(p) has taken a whack on the ankle. He's limping.",
            "The physio sprays something on \(l)'s calf. He'll try to carry on.",
            "\(p) is holding his hamstring. \(club.name)'s bench look worried."
        ]
    }

    static func playingThroughInjury(player: Player, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName
        return [
            "\(p) is clearly not right, but he's waving away the physio.",
            "\(l) is running it off. Brave, but is it wise?",
            "\(p) is playing through the pain for \(club.name).",
            "\(l) is limping, but he's staying on for now.",
            "\(p) grits his teeth and gets on with it."
        ]
    }

    static func injuryOff(player: Player, club: Club, injury: String) -> [String] {
        let p = player.fullName, l = player.lastName
        return [
            "Bad news for \(club.name): \(p) can't continue. It looks like a \(injury).",
            "\(l) goes down without anyone near him. The stretcher is coming on.",
            "\(p) signals to the bench straight away. A \(injury), by the look of it.",
            "The physio shakes his head. \(l) is done for the day.",
            "\(p) leaves the pitch to applause from both sets of fans.",
            "\(l) is in real pain. That doesn't look good at all."
        ]
    }

    static func injuryReplacement(incoming: Player, injured: Player) -> [String] {
        let i = incoming.fullName, o = injured.lastName
        return [
            "\(i) is warming up quickly. He'll replace \(o).",
            "\(i) comes on for the injured \(o).",
            "\(o) is replaced by \(i), who has to be ready from the first whistle.",
            "No time to settle for \(i), who is thrown on for \(o).",
            "\(i) gets an unexpected run-out in place of \(o)."
        ]
    }

    // MARK: - Substitutions

    static func substitution(incoming: Player, outgoing: Player, club: Club, reason: MatchEngine.SubReason) -> [String] {
        let i = incoming.fullName, il = incoming.lastName, o = outgoing.fullName, ol = outgoing.lastName, c = club.name
        switch reason {
        case .injury:
            return [
                "\(ol) can't go on. \(i) comes on in his place.",
                "\(c) have to reshuffle: \(i) for the injured \(o).",
                "\(i) replaces \(o), who heads straight for the medical room."
            ]
        case .fatigue:
            return [
                "Fresh legs for \(c): \(i) replaces the tiring \(o).",
                "\(ol) has given everything. \(il) takes over.",
                "\(o) is applauded off after a big shift. \(i) comes on.",
                "\(c) change it up: \(i) for \(o), who was starting to blow."
            ]
        case .chasing:
            return [
                "\(c) go for it! \(i) on, \(o) off.",
                "Another striker for \(c): \(i) comes on for \(o).",
                "\(c)'s manager throws the dice: \(i) on for \(o).",
                "\(il) is on to add some firepower. \(ol) makes way."
            ]
        case .protecting:
            return [
                "\(c) shore it up: \(i) on, \(o) off.",
                "An extra defender for \(c). \(i) replaces \(o).",
                "\(il) is on to help see this one out. \(ol) makes way.",
                "\(c) settle for what they have: \(i) for \(o)."
            ]
        case .booked:
            return [
                "\(ol) is on a yellow, so the manager takes him off. \(i) is on.",
                "\(c) take no risks: \(i) replaces the booked \(o).",
                "\(i) comes on for \(o), who was skating on thin ice."
            ]
        case .poorForm:
            return [
                "\(ol) hasn't had a kick. \(i) replaces him.",
                "\(o) is taken off after a frustrating afternoon. On comes \(i).",
                "\(c)'s manager has seen enough of \(ol). \(il) is on.",
                "\(i) replaces a subdued \(o)."
            ]
        case .tactical:
            return [
                "\(c) change shape: \(i) on for \(o).",
                "A switch in system for \(c), with \(i) replacing \(o).",
                "\(il) comes on to give \(c) a different look. \(ol) goes off.",
                "\(c) tweak things: \(i) for \(o)."
            ]
        case .manager:
            return [
                "The manager calls on \(i), who replaces \(o).",
                "\(i) comes on for \(o). Fresh ideas for \(c).",
                "\(il) is on. \(ol) shakes the manager's hand on his way off.",
                "\(c) make a change: \(o) off, \(i) on."
            ]
        }
    }

    // MARK: - Goal extras

    static func assistPraise(assister: Player, scorer: Player) -> [String] {
        let a = assister.fullName, al = assister.lastName, s = scorer.lastName
        return [
            "Brilliant from \(a), who saw the run before anyone else.",
            "\(al) put it on a plate for \(s).",
            "The pass from \(al) was weighted to perfection.",
            "\(a) with a no-look ball. Outrageous.",
            "\(al) did the hard work; \(s) just had to finish it.",
            "That delivery from \(al) was too good not to score from.",
            "\(a) unlocks the defence with one pass."
        ]
    }

    static func celebration(scorer: Player, club: Club) -> [String] {
        let s = scorer.fullName, l = scorer.lastName
        return [
            "\(l) runs the length of the touchline, roaring at the fans.",
            "\(s) cups his ear to the away end.",
            "\(l) slides across the turf on his knees.",
            "\(s) is lifted onto his team-mates' shoulders.",
            "\(l) blows a kiss to the crowd.",
            "\(s) makes a heart shape with his hands for his family in the stand.",
            "\(l) does a little dance by the corner flag.",
            "\(s) and his team-mates line up for a rehearsed celebration.",
            "\(l) can't hide his delight. He's sprinting everywhere.",
            "\(s) runs straight back to the centre circle with the ball. He wants more.",
            "\(l) points to the name on the back of his shirt.",
            "The \(club.name) bench empties to join \(l) in celebration."
        ]
    }

    static func keeperReaction(keeper name: String) -> [String] {
        let keeper = name.prefix(1).uppercased() + String(name.dropFirst())
        return [
            "\(keeper) was rooted to the spot.",
            "\(keeper) sank to his knees.",
            "\(keeper) stares at his defence in disbelief.",
            "\(keeper) got fingertips to it, but no more.",
            "\(keeper) was wrong-footed completely.",
            "\(keeper) slams the ball into the back of his own net in frustration."
        ]
    }

    // MARK: - The mood of the ground

    static func atmosphereExtra(home: Club, away: Club, minute: Int, homeGoals: Int, awayGoals: Int) -> [String] {
        let h = home.name, a = away.name
        if minute <= 20 {
            return [
                "\(h) have started on the front foot, pressing high.",
                "Both sides are feeling each other out. Not much in it early on.",
                "\(home.stadium) is rocking in these opening minutes.",
                "\(a) look nervous on the ball. \(h) can sense it.",
                "Plenty of tempo, very little quality so far.",
                "\(a) keep it tight and compact. They've come for a point."
            ]
        }
        if minute >= 75 {
            if homeGoals == awayGoals {
                return [
                    "Into the final quarter, still level. Somebody has to blink.",
                    "Both benches are on their feet. It's end to end now.",
                    "Tired legs, tired minds: mistakes are creeping in.",
                    "\(h)'s fans are urging their side forward for a winner.",
                    "This is anybody's game. Every set piece feels huge."
                ]
            }
            let leader = homeGoals > awayGoals ? h : a
            let trailer = homeGoals > awayGoals ? a : h
            return [
                "\(trailer) are running out of time and ideas.",
                "\(leader) are happy to sit in and soak up the pressure.",
                "The clock is \(leader)'s friend now.",
                "\(trailer) send everyone forward for a set piece.",
                "\(leader)'s fans are already singing about the result."
            ]
        }
        return [
            "\(h) are moving the ball well but lack a final pass.",
            "\(a) are looking for the counter-attack, quick and direct.",
            "A spell of pressure from \(h). \(a) are pinned back.",
            "\(a) are growing into this game.",
            "The midfield battle is fierce. Neither side is giving an inch.",
            "Great noise inside \(home.stadium) as \(h) win a corner.",
            "\(a)'s fans are making themselves heard in the away end.",
            "Plenty of possession, not many clear-cut chances."
        ]
    }

    static func halfTime(home: Club, away: Club, homeGoals: Int, awayGoals: Int) -> [String] {
        let h = home.name, a = away.name
        if homeGoals == awayGoals && homeGoals == 0 {
            return [
                "Goalless at half-time. Both keepers have had a quiet afternoon so far.",
                "The half-time whistle brings a smattering of boos. 0-0, and not much to cheer.",
                "Nothing between \(h) and \(a) after 45 minutes.",
                "0-0 at the interval. A lot of huff and puff, very little end product."
            ]
        }
        if homeGoals == awayGoals {
            return [
                "Level at \(homeGoals)-\(awayGoals) at the break. All to play for.",
                "What a half! \(homeGoals)-\(awayGoals), and nobody wants to leave their seat.",
                "\(h) and \(a) trade blows and go in level."
            ]
        }
        let leader = homeGoals > awayGoals ? h : a
        let trailer = homeGoals > awayGoals ? a : h
        let score = "\(max(homeGoals, awayGoals))-\(min(homeGoals, awayGoals))"
        if abs(homeGoals - awayGoals) >= 3 {
            return [
                "\(leader) are \(score) up at half-time. This is a rout.",
                "Half-time, \(score). \(trailer) will want the dressing room floor to swallow them up.",
                "It could have been more than \(score). \(leader) have been ruthless."
            ]
        }
        return [
            "\(leader) lead \(score) at the break and look comfortable.",
            "\(trailer) need to find something in the second half. \(score) down.",
            "Half-time, and \(leader)'s manager will be pleased with \(score)."
        ]
    }

    static func fullTime(home: Club, away: Club, homeGoals: Int, awayGoals: Int) -> [String] {
        let h = home.name, a = away.name
        if homeGoals == awayGoals {
            return [
                "That's it. \(homeGoals)-\(awayGoals), and nobody will be fully satisfied.",
                "The referee blows for full time. Honours even.",
                "\(h) and \(a) share the spoils.",
                "A draw, \(homeGoals)-\(awayGoals). It could have gone either way."
            ]
        }
        let winner = homeGoals > awayGoals ? h : a
        let loser = homeGoals > awayGoals ? a : h
        let score = "\(max(homeGoals, awayGoals))-\(min(homeGoals, awayGoals))"
        let margin = abs(homeGoals - awayGoals)
        if margin >= 5 {
            return [
                "Utter demolition. \(winner) win \(score), and \(loser) were simply blown away.",
                "\(score)! A massacre. \(winner) were in a different league today.",
                "The scoreboard says \(score), and it doesn't flatter \(winner) one bit.",
                "\(loser)'s fans left long ago. \(winner) win \(score), a result for the history books."
            ]
        }
        if margin >= 3 {
            return [
                "Comfortable in the end: \(winner) win \(score).",
                "\(winner) cruise to a \(score) victory.",
                "\(loser) were outclassed. \(score) to \(winner)."
            ]
        }
        if margin == 1 {
            return [
                "\(winner) hang on to win \(score). What a relief for their fans.",
                "The narrowest of wins for \(winner), but they all count.",
                "\(loser) pushed to the end, but \(winner) win \(score)."
            ]
        }
        return [
            "A deserved \(score) win for \(winner).",
            "\(winner) take all three points, \(score).",
            "\(winner) were the better side and win \(score)."
        ]
    }

    // MARK: - Set pieces and VAR

    static func offside(attacker: Player, club: Club) -> [String] {
        let a = attacker.fullName, l = attacker.lastName
        return [
            "\(a) is caught a yard off. Offside.",
            "\(l) puts it in the net, but the flag is up.",
            "\(club.name)'s move is killed by an offside call against \(l).",
            "\(a) gambles on the run and loses. Offside.",
            "The defenders step up together, and \(l) is stranded offside."
        ]
    }

    static func freeKickGoal(taker: Player, keeper: String) -> [String] {
        let t = taker.fullName, l = taker.lastName, k = keeper
        return [
            "WHAT A FREE KICK! \(t) bends it round the wall and into the top corner. \(k) never had a chance.",
            "\(t) steps up and buries it! A perfect free kick that dips under the bar.",
            "Sensational from \(l)! The free kick swerves late and beats \(k) at his near post.",
            "\(t) curls it over the wall with pace and whip. Unstoppable.",
            "Right in the postage stamp! \(t)'s free kick leaves \(k) grasping at thin air.",
            "\(l) takes three steps and strikes. The ball flies into the net before \(k) has moved.",
            "\(t) has been practising those all week, and it shows. Top bins!",
            "The wall parts, and \(t)'s free kick fizzes through into the corner.",
            "Low and hard under the jumping wall! \(t) catches \(k) completely off guard.",
            "\(l) whips it with the outside of his boot, and it bends away from \(k) into the net.",
            "From way out! \(t) smashes the free kick in off the underside of the bar.",
            "\(t) stands over it like he owns it, then curls it exactly where he wanted."
        ]
    }

    static func penaltyGoal(taker: Player, keeper: String) -> [String] {
        let t = taker.fullName, l = taker.lastName, k = keeper
        return [
            "\(t) waits, \(k) dives, and the ball goes the other way.",
            "Hard and high from \(l). Unsaveable.",
            "\(t) sends \(k) the wrong way. Cool as you like.",
            "\(l) goes low to the corner, and \(k) can't reach it.",
            "No nerves for \(t): bottom corner.",
            "\(t) smashes it straight down the middle as \(k) dives."
        ]
    }

    static func penaltySaved(taker: Player, keeper: Player) -> [String] {
        let t = taker.fullName, k = keeper.fullName, kl = keeper.lastName
        return [
            "Saved by \(k)! He dives low and pushes \(t)'s spot kick away.",
            "\(kl) guesses right and holds the penalty from \(t).",
            "\(t)'s penalty is saved, and \(kl) is mobbed by his team-mates.",
            "Brilliant from \(k), who stays big and blocks \(t)'s kick."
        ]
    }

    static func penaltyMissed(taker: Player, club: Club) -> [String] {
        let t = taker.fullName
        return [
            "\(t)'s penalty clips the outside of the post and goes wide.",
            "\(t) blasts it into the stand. Terrible penalty.",
            "\(t) tries to be clever and chips it over the bar.",
            "\(club.name) are stunned: \(t) has missed from twelve yards."
        ]
    }

    static func cornerCleared(taker: Player, defending: Club) -> [String] {
        let t = taker.fullName, d = defending.name
        return [
            "\(t)'s corner is met by a \(d) head and cleared.",
            "The keeper comes out and catches \(t)'s corner confidently.",
            "\(t) takes it short, but \(d) close it down.",
            "\(t)'s corner doesn't beat the first man.",
            "A flick-on from \(t)'s corner, but \(d) clear the danger.",
            "\(d) win the header from \(t)'s delivery."
        ]
    }

    static func varGoalStands(scorer: Player) -> [String] {
        let s = scorer.fullName
        return [
            "VAR has a look, but there's nothing wrong with it. \(s)'s goal stands.",
            "After the check, the referee points to the centre spot. Goal!",
            "VAR is happy. \(s) was onside, and the goal is given."
        ]
    }

    // MARK: - Penalty shootout

    static func shootoutScored(taker: Player, keeper: String) -> [String] {
        let t = taker.fullName, l = taker.lastName, k = keeper
        return [
            "\(t) steps up... and scores! Straight into the bottom corner.",
            "\(l) sends \(k) the wrong way. Ice in his veins.",
            "\(t) smashes it high into the net. No chance for \(k).",
            "\(l) waits for \(k) to dive and rolls it the other way.",
            "Coolly done by \(t). He barely celebrates.",
            "\(t) goes down the middle as \(k) dives. Scored!",
            "\(l) hits it hard and low. \(k) gets a hand to it, but it's in.",
            "\(t) takes a deep breath, a short run, and buries it.",
            "\(l) picks the top corner. Perfect penalty.",
            "\(t) scores, and runs back to his team-mates on the halfway line, fists clenched."
        ]
    }

    static func shootoutSaved(taker: Player, keeper: Player) -> [String] {
        let t = taker.fullName, k = keeper.fullName, kl = keeper.lastName
        return [
            "SAVED! \(k) dives to his right and keeps out \(t)'s penalty!",
            "\(kl) guesses right and pushes it away! \(t) can't believe it.",
            "What a save from \(k)! \(t)'s penalty is too close to him.",
            "\(kl) stands tall and saves with his legs!",
            "\(k) the hero? He's saved from \(t)!",
            "\(t) goes for the corner, but \(kl) is across in a flash. Saved!"
        ]
    }

    static func shootoutMissed(taker: Player) -> [String] {
        let t = taker.fullName, l = taker.lastName
        return [
            "\(t) blazes it over the bar! A huge miss.",
            "Off the post! \(l)'s penalty hits the woodwork and bounces away.",
            "\(t) drags it wide. He puts his hands on his head.",
            "\(l) slips as he shoots, and it sails high into the crowd.",
            "Off the crossbar! \(t) has missed!",
            "\(t) tries to chip it, and it goes over. What was he thinking?"
        ]
    }

    static func shootoutSuddenDeath(home: Club, away: Club, score: String) -> [String] {
        [
            "Level at \(score) after five each. Sudden death!",
            "\(score) after five penalties. Now one miss could end it.",
            "Neither \(home.name) nor \(away.name) can be separated: \(score). Sudden death it is.",
            "Sudden death at \(score). The tension is unbearable."
        ]
    }
}

// The shootout pools are reached through CommentaryLines like the rest.
extension CommentaryLines {
    /// Set while the engine plays a match nobody will read (two other
    /// clubs): the pools then hand back an empty line instead of building
    /// dozens of sentences to pick one. That text was thrown away within a
    /// week anyway, and building it slowed every simulated round.
    static var quiet: Bool {
        get { forceQuiet || quietForMatch }
        set { quietForMatch = newValue }
    }
    static var quietForMatch = false
    /// On while a batch of other clubs' matches runs on several threads at
    /// once, so one match ending never switches text back on for the others.
    static var forceQuiet = false

    static func shootoutScored(taker: Player, keeper: String) -> [String] { MoreLines.shootoutScored(taker: taker, keeper: keeper) }
    static func shootoutSaved(taker: Player, keeper: Player) -> [String] { MoreLines.shootoutSaved(taker: taker, keeper: keeper) }
    static func shootoutMissed(taker: Player) -> [String] { MoreLines.shootoutMissed(taker: taker) }
    static func shootoutSuddenDeath(home: Club, away: Club, score: String) -> [String] {
        MoreLines.shootoutSuddenDeath(home: home, away: away, score: score)
    }
}
