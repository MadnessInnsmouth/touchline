//
//  CommentaryLines.swift
//  Touchline
//
//  The big book of match commentary: many ways of telling every kind of
//  moment (chances, saves, misses, fouls, cards, knocks, injuries,
//  substitutions, celebrations and the mood of the ground) so a season of
//  matches rarely repeats itself.
//

import Foundation

extension InjuryType {
    /// "a sprained ankle", "ankle ligament damage": for commentary.
    var commentaryPhrase: String {
        switch self {
        case .minorKnock: return "a knock"
        case .muscleStrain: return "a thigh strain"
        case .hamstring: return "a hamstring injury"
        case .ankleLigament: return "ankle ligament damage"
        case .kneeInjury: return "a knee injury"
        case .aclTear: return "a cruciate ligament injury"
        case .brokenBone: return "a fracture"
        case .ankleSprain: return "a sprained ankle"
        case .calfStrain: return "a calf strain"
        }
    }
}

enum CommentaryLines {

    // MARK: - Chances

    static func chance(shooter: Player, assister: Player?, club: Club) -> [String] {
        quiet ? [""] : chanceBase(shooter: shooter, assister: assister, club: club) + MoreLines.chance(shooter: shooter, assister: assister, club: club) + EvenMoreLines.chance(shooter: shooter, assister: assister, club: club)
    }

    static func chanceBase(shooter: Player, assister: Player?, club: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName, c = club.name
        let a = assister?.fullName ?? "a team-mate"
        // Only the line that is used gets built.
        switch Int.random(in: 0..<30) {
        case 0: return ["\(s) carves out a yard of space just outside the box and lets fly with a ferocious drive that whistles inches over the crossbar!"]
        case 1: return ["Great vision from \(a) to thread a ball behind the back line. \(s) takes it in his stride, but his snapshot flashes agonisingly wide."]
        case 2: return ["A scramble in the six-yard box! The ball ricochets around like a pinball before \(s) stabs at it, only for a desperate block to send it behind."]
        case 3: return ["\(s) cuts inside onto his stronger foot and curls one towards the far top corner. It looks in all the way, but shaves the outside of the post!"]
        case 4: return ["Quick build-up from \(c)! \(s) meets a cross from the byline first time, but can't direct the header on target under pressure."]
        case 5: return ["Thunderous strike from 25 yards by \(s)! It skims across the turf and forces the keeper to scramble across his line."]
        case 6: return ["\(s) is unmarked at the back post! He cushions a volley into the ground, but it bounces up and over the bar."]
        case 7: return ["A sweeping move ends with \(s) receiving it in the D. He pulls the trigger quickly and sends it skimming past the post."]
        case 8: return ["A clever flick around the corner sets \(s) into the area! He fires across the face of goal, but there's nobody at the back stick."]
        case 9: return ["\(s) twists his marker inside out and hits the side netting from a tight angle! Half the stadium thought that was in."]
        case 10: return ["\(a) whips in a dangerous delivery and \(s) gets a glancing touch, but it flies a yard wide of the far post."]
        case 11: return ["\(l) bursts onto a loose ball and hits it on the half-volley. It clears the bar by the width of a coat of paint."]
        case 12: return ["\(c) win it high up the pitch and \(s) is in! He shoots early, too early, and it drifts wide."]
        case 13: return ["Lovely one-two between \(a) and \(s) on the edge of the box, but the final shot is dragged just past the upright."]
        case 14: return ["\(s) chests it down, swivels and shoots in one movement. Inches wide! What a goal that would have been."]
        case 15: return ["\(s) attacks the near post and flicks it goalwards. The keeper reacts late, but it's the wrong side of the post."]
        case 16: return ["A long diagonal finds \(s) in space. He takes a touch, steadies himself, and curls it just over."]
        case 17: return ["\(s) wins a header at the far post and nods it back across goal, but nobody in a \(c) shirt gambles on it."]
        case 18: return ["Corner to \(c), it's flicked on, and \(s) is a fraction too late to turn it in at the back post."]
        case 19: return ["\(s) goes for the spectacular, an acrobatic volley from twelve yards. It flies over, but the crowd applaud the effort."]
        case 20: return ["\(a) skips past two and squares for \(s), whose first-time shot is deflected inches wide."]
        case 21: return ["\(s) drives through the middle and unleashes a low shot that whistles past the post with the keeper beaten."]
        case 22: return ["\(l) tries to bend one into the far corner from the left side of the box. It's not far away at all."]
        case 23: return ["\(c) break three against two. \(a) finds \(s), who scuffs his shot at the crucial moment."]
        case 24: return ["A loose pass in midfield and \(s) is away, but he shoots from distance when a run into the box was on."]
        case 25: return ["\(s) dances along the edge of the area before cracking a shot that the defender just gets a toe to."]
        case 26: return ["Low cross, \(s) slides in, and it's agonisingly out of reach. The ball rolls across the six-yard box and out."]
        case 27: return ["\(s) meets \(a)'s free kick with a diving header that skims the top of the crossbar."]
        case 28: return ["The ball sits up nicely for \(s) on the edge of the box and he hits it sweetly, but straight into a defender's chest."]
        default: return ["\(s) gets in behind on the overlap and drills it across goal. It needs a touch, and doesn't get one."]
        }
    }

    // MARK: - Saves

    static func bigSave(keeper: Player, shooter: Player, keeperClub: Club) -> [String] {
        quiet ? [""] : bigSaveBase(keeper: keeper, shooter: shooter, keeperClub: keeperClub) + MoreLines.bigSave(keeper: keeper, shooter: shooter, keeperClub: keeperClub) + EvenMoreLines.bigSave(keeper: keeper, shooter: shooter, keeperClub: keeperClub)
    }

    static func bigSaveBase(keeper: Player, shooter: Player, keeperClub: Club) -> [String] {
        let k = keeper.fullName, kl = keeper.lastName, s = shooter.fullName
        // Only the line that is used gets built.
        switch Int.random(in: 0..<24) {
        case 0: return ["WHAT A REFLEX STOP! \(s) looked certain to score from point-blank range, but \(k) flung out a strong hand to tip it over!"]
        case 1: return ["\(k) comes to \(keeperClub.name)'s rescue! \(s) was clean through, but the keeper stood tall and smothered the one-on-one."]
        case 2: return ["Incredible agility from \(k)! The shot was dipping into the top corner before a full-stretch fingertip save."]
        case 3: return ["Double save from \(k)! He parries the first effort, then reacts superbly to block the rebound with his legs!"]
        case 4: return ["A flying save! \(s) unleashed a venomous curler, but \(k) launched himself across goal to push it round the post."]
        case 5: return ["Pure bravery! \(k) dives at the feet of \(s) to snatch the ball away just as he was about to shoot."]
        case 6: return ["Strong wrists from \(k)! \(s) struck it with immense power from twelve yards, but the keeper parried it firmly away."]
        case 7: return ["A crucial intervention by \(k)! An outstretched boot deflects what looked a certain goal behind for a corner."]
        case 8: return ["HOW HAS HE SAVED THAT?! \(s)'s header is going in until \(kl) somehow claws it off the line."]
        case 9: return ["\(k) makes himself enormous. \(s) tries to go round him, then past him, and \(kl) blocks both."]
        case 10: return ["\(s) volleys from eight yards and \(k) beats it away with both fists. Outstanding goalkeeping."]
        case 11: return ["Save of the season contender! \(k) changes direction mid-dive to keep out \(s)'s deflected shot."]
        case 12: return ["\(s) picks his spot, low to the left, and \(k) gets down like a cat to turn it past the post."]
        case 13: return ["\(k) is off his line in a flash to close down \(s), who has to shoot early. Saved!"]
        case 14: return ["Point-blank! \(s) can't believe it. \(kl) didn't even see it, he just stuck out a hand and it hit him."]
        case 15: return ["\(s) catches it perfectly from the edge of the area and \(k) flies to his right to tip it onto the bar and over!"]
        case 16: return ["\(k) spreads himself brilliantly to deny \(s), who had the whole goal to aim at."]
        case 17: return ["A one-handed save from \(k), back-pedalling to keep out \(s)'s looping header."]
        case 18: return ["\(s) goes for the far corner, \(k) goes with it, and the keeper's fingertips win the battle."]
        case 19: return ["\(keeperClub.name)'s fans are chanting \(kl)'s name after that stop from \(s)'s close-range effort."]
        case 20: return ["Brilliant from \(k)! \(s)'s shot took a deflection and the keeper still adjusted to palm it away."]
        case 21: return ["\(k) makes it look easy, but that was a superb save, low and strong to keep out \(s)."]
        case 22: return ["The rebound falls to \(s), who smashes it goalward, and \(k) is up off the floor to save that too!"]
        default: return ["\(s) slips through and dinks it, but \(k) reads it and claws the ball out from under the bar."]
        }
    }

    static func goodSave(keeper: Player, shooter: Player) -> [String] {
        quiet ? [""] : goodSaveBase(keeper: keeper, shooter: shooter) + MoreLines.goodSave(keeper: keeper, shooter: shooter) + EvenMoreLines.goodSave(keeper: keeper, shooter: shooter)
    }

    static func goodSaveBase(keeper: Player, shooter: Player) -> [String] {
        let k = keeper.fullName, s = shooter.fullName
        // Only the line that is used gets built.
        switch Int.random(in: 0..<12) {
        case 0: return ["\(s) gets a clean strike away from inside the box, but \(k) is down well to push it round the post."]
        case 1: return ["Good save from \(k), standing firm to block \(s)'s shot from close range."]
        case 2: return ["\(s) drives it low towards the far corner; \(k) gets across and turns it away."]
        case 3: return ["\(k) reads \(s)'s near-post effort and smothers it at the second attempt."]
        case 4: return ["\(s) shoots on the turn and \(k) has to be alert to beat it away."]
        case 5: return ["\(k) gets two strong hands to \(s)'s header and holds on under pressure."]
        case 6: return ["A firm shot from \(s), but \(k) is well positioned and pushes it to safety."]
        case 7: return ["\(s) tries to squeeze it in at the near post; \(k) is having none of it."]
        case 8: return ["\(k) makes a smart save down to his left from \(s)'s curling effort."]
        case 9: return ["\(s)'s angled drive is tipped wide by the alert \(k)."]
        case 10: return ["\(k) tips \(s)'s dipping effort over the crossbar. Corner."]
        default: return ["\(s) gets his shot away quickly, but \(k) gets his body behind it."]
        }
    }

    static func routineSave(keeper: Player, shooter: Player) -> [String] {
        quiet ? [""] : routineSaveBase(keeper: keeper, shooter: shooter) + MoreLines.routineSave(keeper: keeper, shooter: shooter) + EvenMoreLines.routineSave(keeper: keeper, shooter: shooter)
    }

    static func routineSaveBase(keeper: Player, shooter: Player) -> [String] {
        let k = keeper.fullName, s = shooter.fullName
        // Only the line that is used gets built.
        switch Int.random(in: 0..<12) {
        case 0: return ["\(s) tries his luck from distance. Straight at \(k), who gathers comfortably."]
        case 1: return ["A tame effort from \(s) rolls through to \(k)."]
        case 2: return ["\(s) hits it first time from the edge of the area; \(k) holds on without fuss."]
        case 3: return ["Half-chance for \(s), but the shot lacks power and \(k) collects."]
        case 4: return ["\(s) shoots from a narrow angle. \(k) covers his near post and gathers."]
        case 5: return ["A looping header from \(s) drops into \(k)'s arms."]
        case 6: return ["\(s) has a go on the swivel, but it's a comfortable catch for \(k)."]
        case 7: return ["\(k) watches \(s)'s bobbling shot all the way into his gloves."]
        case 8: return ["Speculative from \(s), and \(k) barely has to move."]
        case 9: return ["\(s) drags his shot towards the near post; \(k) falls on it."]
        case 10: return ["\(k) claims \(s)'s scuffed effort at the second attempt."]
        default: return ["A routine stop for \(k) from \(s)'s low drive."]
        }
    }

    // MARK: - Misses

    static func bigMiss(shooter: Player, club: Club) -> [String] {
        quiet ? [""] : bigMissBase(shooter: shooter, club: club) + MoreLines.bigMiss(shooter: shooter, club: club) + EvenMoreLines.bigMiss(shooter: shooter, club: club)
    }

    static func bigMissBase(shooter: Player, club: Club) -> [String] {
        let s = shooter.fullName, l = shooter.lastName, c = club.name
        // Only the line that is used gets built.
        switch Int.random(in: 0..<21) {
        case 0: return ["HOW DID HE MISS THAT?! The ball was served on a plate inside the six-yard box, but \(s) somehow skewed it wide!"]
        case 1: return ["A wasted opportunity for \(c). \(s) had time and space to pick his spot, but rushed it and blasted it into the stands."]
        case 2: return ["Groans around the ground as \(s) drags his effort wide when passing to a team-mate was the better option."]
        case 3: return ["\(s) holds his head in his hands. He created the opening with fantastic footwork, but snatched at the finish."]
        case 4: return ["A great counter-attack comes to nothing. \(s) was in on goal with runners either side, but his chip drifted over."]
        case 5: return ["Frustration as \(s) scuffs a tame shot into the turf from a prime scoring position."]
        case 6: return ["\(s) blazes over! With the defence retreating, he opted for power over placement and cleared the bar by ten yards."]
        case 7: return ["A glorious delivery went begging as \(s) mistimed his jump, brushing the ball with his shoulder."]
        case 8: return ["Open goal! And \(s) has put it wide! He'll be seeing that one in his sleep tonight."]
        case 9: return ["\(l) only had the keeper to beat, and he passed it straight to him."]
        case 10: return ["\(s) was on his own six yards out and headed it over. The \(c) bench can't believe it."]
        case 11: return ["One-on-one, and \(s) tries to round the keeper but takes it too wide. The chance is gone."]
        case 12: return ["\(s) slides in at the back post and somehow gets it all wrong. The ball goes behind off his shin."]
        case 13: return ["That should be a goal! \(s) has two bites at it from a yard out and misses both."]
        case 14: return ["\(s) gets under it completely and it balloons over. A huge let-off."]
        case 15: return ["\(l) goes for the corner when he could have walked it in. Wide."]
        case 16: return ["\(c) cut the defence open, and \(s) shoots straight at the only defender on the line."]
        case 17: return ["The ball falls kindly for \(s) in the box, and he side-foots it the wrong side of the post. Big chance."]
        case 18: return ["\(s) tries to place it and gets no power on it at all. It rolls harmlessly wide."]
        case 19: return ["\(s) leans back and lifts it over from the penalty spot. He knows he should have scored."]
        default: return ["The keeper is stranded and \(s) hits the side netting from eight yards. What a chance!"]
        }
    }

    static func woodwork(shooter: Player) -> [String] {
        quiet ? [""] : woodworkBase(shooter: shooter) + MoreLines.woodwork(shooter: shooter) + EvenMoreLines.woodwork(shooter: shooter)
    }

    static func woodworkBase(shooter: Player) -> [String] {
        let s = shooter.fullName, l = shooter.lastName
        // Only the line that is used gets built.
        switch Int.random(in: 0..<13) {
        case 0: return ["OFF THE BAR! \(s) crashes a thunderbolt against the crossbar! The frame is still shaking as it's scrambled clear."]
        case 1: return ["OFF THE POST! A beautiful curling strike from \(s) beats the keeper, but smacks the inside of the far post and bounces out!"]
        case 2: return ["HOW HAS THAT STAYED OUT?! \(s)'s header loops over the keeper, hits the bar, bounces on the line and is hooked clear!"]
        case 3: return ["WOODWORK AGAIN! \(s) drills a low drive that comes back off the base of the post with the keeper beaten."]
        case 4: return ["\(s) hits the bar from 30 yards! The ball comes down and is booted to safety."]
        case 5: return ["Unlucky \(l)! His deflected shot loops onto the top of the crossbar."]
        case 6: return ["The post saves the keeper! \(s)'s shot was going in all the way."]
        case 7: return ["\(s)'s header thuds against the upright. Inches from a goal."]
        case 8: return ["Off the inside of the post and along the line! \(s) cannot believe it hasn't gone in."]
        case 9: return ["\(s) volleys against the underside of the bar. It comes down, and the referee says it hasn't crossed the line."]
        case 10: return ["The crossbar is still vibrating after \(s)'s free kick crashed against it."]
        case 11: return ["\(s) rattles the post with a low shot. The rebound is cleared before anyone can react."]
        default: return ["Agonising for \(l)! He beats the keeper with a lovely chip that hits the bar and bounces away."]
        }
    }

    static func decentMiss(shooter: Player, club: Club) -> [String] {
        quiet ? [""] : decentMissBase(shooter: shooter, club: club) + MoreLines.decentMiss(shooter: shooter, club: club) + EvenMoreLines.decentMiss(shooter: shooter, club: club)
    }

    static func decentMissBase(shooter: Player, club: Club) -> [String] {
        let s = shooter.fullName
        // Only the line that is used gets built.
        switch Int.random(in: 0..<11) {
        case 0: return ["\(s) finds a yard of space in the box but drags his shot wide of the far post."]
        case 1: return ["Decent opening for \(club.name): \(s) meets the cross but his header goes over."]
        case 2: return ["\(s) gets on the end of a cut-back and side-foots it the wrong side of the post."]
        case 3: return ["\(s) shoots across goal from an angle. Wide."]
        case 4: return ["\(s) catches it on the volley, but it flies a couple of yards over."]
        case 5: return ["\(s) gets a header in from the corner, but it lacks direction."]
        case 6: return ["\(s) turns sharply in the area and shoots, but it curls wide."]
        case 7: return ["A clever run from \(s), but his finish isn't as good. Over the bar."]
        case 8: return ["\(s) hits it with the outside of his foot and it bends away from the target."]
        case 9: return ["\(s) can't keep his shot down from twelve yards."]
        default: return ["\(s) tries to tuck it inside the near post and misses by a foot."]
        }
    }

    static func poorMiss(shooter: Player, club: Club) -> [String] {
        quiet ? [""] : poorMissBase(shooter: shooter, club: club) + MoreLines.poorMiss(shooter: shooter, club: club) + EvenMoreLines.poorMiss(shooter: shooter, club: club)
    }

    static func poorMissBase(shooter: Player, club: Club) -> [String] {
        let s = shooter.fullName
        // Only the line that is used gets built.
        switch Int.random(in: 0..<11) {
        case 0: return ["\(s) has a go from 30 yards. It sails well over."]
        case 1: return ["Ambitious from \(s), whose long-range effort never troubles the target."]
        case 2: return ["\(s) snatches at a half-chance and slices it into the stand."]
        case 3: return ["Speculative from \(s). Off target."]
        case 4: return ["\(s) shoots from distance and the ball ends up nearer the corner flag."]
        case 5: return ["\(club.name) work it to \(s), whose effort from range is high and wide."]
        case 6: return ["\(s) tries the spectacular and gets it badly wrong."]
        case 7: return ["A hopeful strike from \(s) that the keeper watches sail past."]
        case 8: return ["\(s) leans back on it and the ball disappears into the crowd."]
        case 9: return ["Wild from \(s). That one is still going."]
        default: return ["\(s) has a pop from an angle. It goes for a goal kick."]
        }
    }

    static func blocked(shooter: Player, club: Club, defending: Club) -> [String] {
        quiet ? [""] : blockedBase(shooter: shooter, club: club, defending: defending) + MoreLines.blocked(shooter: shooter, club: club, defending: defending) + EvenMoreLines.blocked(shooter: shooter, club: club, defending: defending)
    }

    static func blockedBase(shooter: Player, club: Club, defending: Club) -> [String] {
        let s = shooter.fullName, d = defending.name
        // Only the line that is used gets built.
        switch Int.random(in: 0..<12) {
        case 0: return ["\(s) shapes to shoot from inside the area, but a \(d) defender throws himself in the way."]
        case 1: return ["Big block! \(s)'s goal-bound effort cannons off a body in the six-yard box."]
        case 2: return ["\(club.name) work it to \(s), whose shot is charged down at the last moment."]
        case 3: return ["Brave defending from \(d): \(s)'s strike is blocked on the line."]
        case 4: return ["\(s) winds up for the shot and a sliding defender gets there first."]
        case 5: return ["\(d) put bodies on the line! \(s)'s shot hits a defender and loops away."]
        case 6: return ["\(s)'s shot is blocked, the rebound is blocked again. \(d) are defending for their lives."]
        case 7: return ["Superb last-ditch block from \(d) to deny \(s)."]
        case 8: return ["\(s) gets the shot away, but it smacks into the defender's back."]
        case 9: return ["Charged down! \(s) never got a clean sight of goal."]
        case 10: return ["A crowded box, and \(s)'s shot hits a wall of \(d) shirts."]
        default: return ["\(s) drops the shoulder and shoots, but it's blocked behind for a corner."]
        }
    }

    static func freeKickSaved(taker: Player) -> [String] {
        quiet ? [""] : freeKickSavedBase(taker: taker) + MoreLines.freeKickSaved(taker: taker)
    }

    static func freeKickSavedBase(taker: Player) -> [String] {
        let t = taker.fullName
        // Only the line that is used gets built.
        switch Int.random(in: 0..<10) {
        case 0: return ["\(t) curls the free kick over the wall, but the keeper is equal to it."]
        case 1: return ["\(t) goes for goal from the set piece. Saved, low to the keeper's left."]
        case 2: return ["Free kick in a dangerous spot. \(t) hits it well, but straight at the keeper."]
        case 3: return ["\(t) whips it over the wall and the keeper tips it over the bar."]
        case 4: return ["\(t) tries to beat the keeper at his near post. He's ready for it."]
        case 5: return ["A powerful free kick from \(t) is beaten away by the keeper."]
        case 6: return ["\(t) dips it over the wall and the keeper has to stretch to push it out."]
        case 7: return ["\(t) goes low under the jumping wall, but the keeper has it covered."]
        case 8: return ["Lovely technique from \(t), and a lovely save to match it."]
        default: return ["\(t)'s free kick takes a nick off the wall and the keeper adjusts to hold it."]
        }
    }

    // MARK: - Fouls

    static func foul(player: Player, victim: Player?, club: Club) -> [String] {
        quiet ? [""] : foulBase(player: player, victim: victim, club: club) + MoreLines.foul(player: player, victim: victim, club: club) + EvenMoreLines.foul(player: player, victim: victim, club: club)
    }

    static func foulBase(player: Player, victim: Player?, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName, c = club.name
        let v = victim?.fullName ?? "his opponent"
        let vl = victim?.lastName ?? "the attacker"
        // Only the line that is used gets built.
        switch Int.random(in: 0..<36) {
        case 0: return ["\(p) clips the heels of \(v) and the referee blows for a free kick."]
        case 1: return ["Free kick. \(p) leans into \(v) and sends him sprawling."]
        case 2: return ["\(p) goes through the back of \(v). The referee has a word."]
        case 3: return ["\(v) is too quick for \(p), who brings him down with a cynical little trip."]
        case 4: return ["A shirt pull from \(p) on \(v). Free kick, and a stern look from the referee."]
        case 5: return ["\(p) mistimes his challenge on \(v) and the whistle goes."]
        case 6: return ["\(v) shields the ball well and \(p) can only stop him by fouling him."]
        case 7: return ["Clumsy from \(l). He catches \(vl) on the ankle as he tries to nick the ball."]
        case 8: return ["\(p) and \(v) tangle on the halfway line. Free kick given against \(l)."]
        case 9: return ["\(v) goes down under a challenge from \(p). The referee gives it."]
        case 10: return ["\(p) leaves a bit on \(v). Nothing more than a free kick, the referee decides."]
        case 11: return ["Hand on the back from \(p), and \(v) hits the deck. Foul."]
        case 12: return ["\(p) blocks off \(v)'s run. The referee spots it and penalises \(c)."]
        case 13: return ["\(v) skips past one challenge but \(p) takes his legs from under him."]
        case 14: return ["\(p) wins the ball but goes through \(v) to get it. Free kick."]
        case 15: return ["A frustrated \(p) bundles into \(v). The referee waves play on, then pulls it back for the foul."]
        case 16: return ["\(v) is held back by \(p) as he tries to spin away. The referee isn't fooled."]
        case 17: return ["\(p) slides in late on \(v). That one stung, and \(c)'s defender knows it."]
        case 18: return ["Aerial challenge between \(p) and \(v), and \(l) used his arm. Free kick."]
        case 19: return ["\(p) stands on \(v)'s foot as they jostle for the ball. Free kick."]
        case 20: return ["\(v) gets his body between man and ball, and \(p) climbs all over him."]
        case 21: return ["\(p) dives in, \(v) has already gone, and the foul is given."]
        case 22: return ["Petty from \(l), a little kick at \(vl)'s heels after the ball has gone."]
        case 23: return ["\(p) catches \(v) with a trailing leg. Accidental, but a foul all the same."]
        case 24: return ["\(v) is bundled over by \(p) on the edge of the area. The referee points to the spot of the foul, just outside."]
        case 25: return ["\(p) gets nothing but man as he lunges at \(v). The crowd howl for a card, but the referee shows restraint."]
        case 26: return ["\(v) tries to turn \(p), who simply pulls him back. Free kick."]
        case 27: return ["\(p) slides in and takes \(v) out near the touchline. \(c) are breaking up the play."]
        case 28: return ["Obstruction by \(p) on \(v). Indirect free kick, the referee signals."]
        case 29: return ["\(p) gives \(v) a shove in the back as they chase a long ball. Foul."]
        case 30: return ["\(v) holds off \(p) and draws the foul. Clever play."]
        case 31: return ["\(p) is penalised for a high boot as he challenges \(v) for a bouncing ball."]
        case 32: return ["\(v) goes down a little easily under \(p)'s challenge, but the referee gives the free kick."]
        case 33: return ["\(p) tugs at \(v)'s arm. The referee is close by and blows straight away."]
        case 34: return ["A crunching tackle from \(p) sends \(v) flying. The referee decides it was a foul but no more."]
        default: return ["\(p) arrives a fraction late on \(v). The referee plays advantage, then goes back for the foul."]
        }
    }

    // MARK: - Cards

    static func yellow(player: Player, victim: Player?, club: Club) -> [String] {
        quiet ? [""] : yellowBase(player: player, victim: victim, club: club) + MoreLines.yellow(player: player, victim: victim, club: club) + EvenMoreLines.yellow(player: player, victim: victim, club: club)
    }

    static func yellowBase(player: Player, victim: Player?, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName, c = club.name
        let v = victim?.fullName ?? "his opponent"
        // Only the line that is used gets built.
        switch Int.random(in: 0..<28) {
        case 0: return ["Late challenge by \(p) on \(v). He arrived a fraction after the ball had gone and wiped him out. A deserved caution."]
        case 1: return ["Tactical foul. \(p) pulls back \(v)'s shirt to stop a dangerous break. The referee reaches into his pocket without hesitation."]
        case 2: return ["Dissent from \(p). After disputing a decision in the referee's face, he talks himself into the book."]
        case 3: return ["Persistent fouling. After several warnings, \(p) brings down \(v) once too often and is booked."]
        case 4: return ["A heavy sliding tackle. \(p) got a piece of the ball, but followed through on \(v). Yellow card."]
        case 5: return ["\(p) scythes down \(v) on the counter. A textbook booking."]
        case 6: return ["\(p) goes in high on \(v) and the referee has no hesitation. Yellow."]
        case 7: return ["\(v) was away until \(p) dragged him down. Booked, and he knows it."]
        case 8: return ["\(p) clatters into \(v) from behind. The referee books him and has a long word."]
        case 9: return ["\(l) is booked for a reckless lunge on \(v). He can't have any complaints."]
        case 10: return ["\(p) kicks the ball away after the whistle. Silly, and it earns him a yellow card."]
        case 11: return ["\(p) is shown a yellow for an elbow as he challenges \(v) in the air."]
        case 12: return ["\(p) chops down \(v) as he breaks through midfield. \(c) take one for the team, and \(l) is booked."]
        case 13: return ["\(p) protests too much about the free kick and the referee books him for dissent."]
        case 14: return ["\(p) leaves his foot in on \(v). The referee shows him the yellow card."]
        case 15: return ["A cynical trip on \(v) by \(p) halts the break. It's a booking."]
        case 16: return ["\(p) wraps an arm around \(v)'s neck at a corner. The referee spots it: yellow card."]
        case 17: return ["\(p) is cautioned for simulation, the referee deciding he went down far too easily."]
        case 18: return ["\(p) and \(v) square up after a challenge. The referee books \(l) as the instigator."]
        case 19: return ["\(p) races in and takes out \(v) near the corner flag. A clear yellow."]
        case 20: return ["Into the book goes \(p), for a rugby tackle on the marauding \(v)."]
        case 21: return ["\(p) handles deliberately to stop \(v)'s pass. Yellow card."]
        case 22: return ["\(p) dives in, misses the ball by a mile and catches \(v). Booked."]
        case 23: return ["\(p) leaves the wall before the free kick is taken and is booked for encroachment."]
        case 24: return ["\(p)'s challenge on \(v) has the crowd on their feet. The referee settles for yellow."]
        case 25: return ["\(v) skins \(p) for pace, and \(l) is booked for the shirt-pull that follows."]
        case 26: return ["\(p) goes to ground and takes man and ball. The referee thinks it's more man: yellow."]
        default: return ["That's a booking for \(p). \(v) needs treatment after the challenge."]
        }
    }

    static func straightRed(player: Player, victim: Player?, club: Club) -> [String] {
        quiet ? [""] : straightRedBase(player: player, victim: victim, club: club) + MoreLines.straightRed(player: player, victim: victim, club: club)
    }

    static func straightRedBase(player: Player, victim: Player?, club: Club) -> [String] {
        let p = player.fullName, c = club.name
        let v = victim?.fullName ?? "his opponent"
        // Only the line that is used gets built.
        switch Int.random(in: 0..<14) {
        case 0: return ["HE'S OFF! A reckless, two-footed lunge on \(v) leaves the referee no choice. Straight red for \(p)! \(c) are down to ten!"]
        case 1: return ["DISASTER FOR \(c.uppercased())! \(p) hauls back \(v), who was clean through on goal. Denial of a goalscoring opportunity. Off he goes!"]
        case 2: return ["DRAMA! Tempers boil over, and the referee sees \(p) raise his hands to \(v). The red card comes out amid furious protests!"]
        case 3: return ["Red card! \(p) goes in over the ball on \(v), studs up. That's a horror challenge and he's gone."]
        case 4: return ["\(p) is sent off! He lashes out at \(v) off the ball and the assistant has seen everything."]
        case 5: return ["STRAIGHT RED! \(p) went through \(v) like he wasn't there. A dangerous, dangerous tackle."]
        case 6: return ["\(p) is the last man and brings down \(v) on the edge of the box. The referee reaches for red."]
        case 7: return ["An elbow from \(p) into \(v)'s face. Violent conduct. Off!"]
        case 8: return ["\(p) dives in with both feet and catches \(v) high on the shin. The referee doesn't hesitate: red card."]
        case 9: return ["\(c) are down to ten men! \(p) handles on the line to deny \(v) and is dismissed."]
        case 10: return ["A moment of madness from \(p), who stamps on \(v). The red card is shown immediately."]
        case 11: return ["\(p) is shown a straight red for a wild challenge on \(v). He trudges off without looking back."]
        case 12: return ["The referee consults the monitor and upgrades it: \(p)'s tackle on \(v) is a red card!"]
        default: return ["Off he goes! \(p) loses his head and headbutts \(v). Unforgivable."]
        }
    }

    static func secondYellow(player: Player, victim: Player?, club: Club) -> [String] {
        quiet ? [""] : secondYellowBase(player: player, victim: victim, club: club) + MoreLines.secondYellow(player: player, victim: victim, club: club)
    }

    static func secondYellowBase(player: Player, victim: Player?, club: Club) -> [String] {
        let p = player.fullName, l = player.lastName, c = club.name
        let v = victim?.fullName ?? "his opponent"
        // Only the line that is used gets built.
        switch Int.random(in: 0..<12) {
        case 0: return ["SECOND YELLOW! \(p) mistimes a trip on \(v) to stop a counter. A second caution, then the red. He walks off in disbelief."]
        case 1: return ["\(p) was walking a tightrope and he's fallen off. A second booking for the foul on \(v), and \(c) are down to ten."]
        case 2: return ["That's two yellows for \(p)! He couldn't resist going in on \(v), and now he's off."]
        case 3: return ["Silly, silly. \(p), already booked, pulls back \(v) and gets his marching orders."]
        case 4: return ["\(l) dives in on \(v) when he didn't need to. Second yellow, red card, and an early bath."]
        case 5: return ["The referee had warned him. \(p) brings down \(v) again and sees a second yellow."]
        case 6: return ["\(p) argues with the referee, already on a yellow. Big mistake: a second card, and he's off."]
        case 7: return ["Off goes \(p)! A second booking for kicking the ball away. His manager is furious."]
        case 8: return ["\(p) goes to ground on \(v), already on a booking. Off!"]
        case 9: return ["Red card for \(p) after a second bookable offence, a late one on \(v)."]
        case 10: return ["\(c)'s manager wanted him off before this happened. \(p) takes down \(v) and gets a second yellow."]
        default: return ["And that's that for \(p). A tug on \(v)'s shirt brings a second yellow and a red."]
        }
    }

    static func timeWasting(player: Player, club: Club) -> [String] {
        quiet ? [""] : timeWastingBase(player: player, club: club) + MoreLines.timeWasting(player: player, club: club)
    }

    static func timeWastingBase(player: Player, club: Club) -> [String] {
        let p = player.fullName, c = club.name
        // Only the line that is used gets built.
        switch Int.random(in: 0..<8) {
        case 0: return ["\(p) takes an age over the restart and the referee has seen enough. Booked for time-wasting."]
        case 1: return ["\(c) are running the clock down and \(p) pays for it with a yellow card."]
        case 2: return ["The referee books \(p) for delaying the restart. The crowd make their feelings known."]
        case 3: return ["\(p) walks the ball to the spot at a funeral pace. Yellow card."]
        case 4: return ["\(p) is booked for kicking the ball away to waste time."]
        case 5: return ["Cramp, apparently, for \(p). The referee isn't convinced and books him for time-wasting."]
        case 6: return ["\(p) holds onto the ball at a throw-in until the referee shows him a card."]
        default: return ["\(c) have been slowing it down all half, and \(p) is the one who gets booked for it."]
        }
    }

    // MARK: - Knocks and injuries

    static func knock(player: Player, club: Club) -> [String] {
        quiet ? [""] : knockBase(player: player, club: club) + MoreLines.knock(player: player, club: club) + EvenMoreLines.knock(player: player, club: club)
    }

    static func knockBase(player: Player, club: Club) -> [String] {
        let p = player.fullName, c = club.name
        // Only the line that is used gets built.
        switch Int.random(in: 0..<13) {
        case 0: return ["\(p) needs treatment after a heavy challenge, but he's back on his feet and carries on."]
        case 1: return ["\(p) goes down holding his ankle. The physio has a look; he'll try to run it off."]
        case 2: return ["A knock for \(p), who limps for a few moments before carrying on. \(c)'s bench will be watching him."]
        case 3: return ["Play is held up while \(p) is treated for a dead leg. He continues, gingerly."]
        case 4: return ["\(p) takes a boot to the shin. Some magic spray, and he's back up."]
        case 5: return ["\(p) lands awkwardly after a header and stays down. After treatment, he's OK to continue."]
        case 6: return ["A clash of heads! \(p) is checked over by the medical staff and allowed to carry on."]
        case 7: return ["\(p) is caught in the face by a flailing arm. He's patched up and back on."]
        case 8: return ["\(p) is limping, but signals to the bench that he can continue."]
        case 9: return ["\(p) gets a whack on the thigh. He's hobbling, but stays on."]
        case 10: return ["Treatment for \(p), who rolled his ankle. He tests it, nods, and carries on."]
        case 11: return ["\(p) is winded after a collision and needs a minute. He's fine to continue."]
        default: return ["\(p) needs strapping on his knee, but he won't be coming off just yet."]
        }
    }

    static func playingThroughInjury(player: Player, club: Club) -> [String] {
        quiet ? [""] : playingThroughInjuryBase(player: player, club: club) + MoreLines.playingThroughInjury(player: player, club: club)
    }

    static func playingThroughInjuryBase(player: Player, club: Club) -> [String] {
        let p = player.fullName, c = club.name
        // Only the line that is used gets built.
        switch Int.random(in: 0..<9) {
        case 0: return ["\(p) pulls up and grabs the back of his thigh. He insists he can carry on, but he's clearly not right."]
        case 1: return ["\(p) is hobbling. He waves away the physio for now, but \(c) may need to make a change."]
        case 2: return ["Something has gone for \(p). He's still out there, but he's a passenger at the moment."]
        case 3: return ["\(p) is running at half pace. That looks like a muscle problem."]
        case 4: return ["\(p) is clutching his hamstring between plays. He wants to stay on, but it looks a gamble."]
        case 5: return ["\(p) has gone very quiet since that challenge, and he's limping badly."]
        case 6: return ["The \(c) bench are talking to the physio about \(p), who is struggling to run."]
        case 7: return ["\(p) stretches his calf every time the ball goes dead. He won't last much longer."]
        default: return ["\(p) is trying to run it off. He can barely jog."]
        }
    }

    static func injuryOff(player: Player, club: Club, injury: String) -> [String] {
        quiet ? [""] : injuryOffBase(player: player, club: club, injury: injury) + MoreLines.injuryOff(player: player, club: club, injury: injury)
    }

    static func injuryOffBase(player: Player, club: Club, injury: String) -> [String] {
        let p = player.fullName, c = club.name
        let capitalised = injury.prefix(1).uppercased() + String(injury.dropFirst())
        // Only the line that is used gets built.
        switch Int.random(in: 0..<12) {
        case 0: return ["Play stops as \(p) goes down clutching his leg in obvious pain. The physios rush on, and he's signalled off with what looks like \(injury)."]
        case 1: return ["Bad news for \(c). \(p) pulls up sharply and sits on the turf. It looks like \(injury), and he can't continue."]
        case 2: return ["\(p) goes down after the challenge and doesn't get up. The stretcher is called for. It looks like \(injury)."]
        case 3: return ["\(p) tries to carry on but it's no good. He limps off with what looks like \(injury)."]
        case 4: return ["A worrying moment. \(p) is down, the medical team are on, and he's helped off with \(injury)."]
        case 5: return ["\(p) lands awkwardly and immediately signals to the bench. That looks like \(injury)."]
        case 6: return ["The applause rings round the ground as \(p) is carried off. It looks like \(injury), and \(c) will be sweating on the scan."]
        case 7: return ["\(p) clutches the back of his leg after a sprint. It's \(injury), by the look of it, and he's done for the day."]
        case 8: return ["\(p) goes over on his ankle and is in real pain. \(capitalised) is the early fear."]
        case 9: return ["\(c)'s physio shakes his head. \(p) is coming off with \(injury)."]
        case 10: return ["\(p) is helped off with his arms around two members of the medical staff. It looks like \(injury)."]
        default: return ["\(p) sinks to the floor in tears. That looks like \(injury), and a long lay-off could follow."]
        }
    }

    /// Appended to an injury once the replacement comes on.
    static func injuryReplacement(incoming: Player, injured: Player) -> [String] {
        quiet ? [""] : injuryReplacementBase(incoming: incoming, injured: injured) + MoreLines.injuryReplacement(incoming: incoming, injured: injured)
    }

    static func injuryReplacementBase(incoming: Player, injured: Player) -> [String] {
        let i = incoming.fullName, o = injured.lastName
        // Only the line that is used gets built.
        switch Int.random(in: 0..<6) {
        case 0: return ["\(i) comes on in his place."]
        case 1: return ["\(i) replaces him."]
        case 2: return ["\(i) is sent on to take \(o)'s place."]
        case 3: return ["\(i) strips off on the touchline and comes on for \(o)."]
        case 4: return ["On comes \(i) as the replacement."]
        default: return ["\(i) is the man to replace \(o)."]
        }
    }

    // MARK: - Substitutions

    static func substitution(incoming: Player, outgoing: Player, club: Club, reason: MatchEngine.SubReason) -> [String] {
        quiet ? [""] : substitutionBase(incoming: incoming, outgoing: outgoing, club: club, reason: reason) + MoreLines.substitution(incoming: incoming, outgoing: outgoing, club: club, reason: reason)
    }

    static func substitutionBase(incoming: Player, outgoing: Player, club: Club, reason: MatchEngine.SubReason) -> [String] {
        let i = incoming.fullName, o = outgoing.fullName, ol = outgoing.lastName, c = club.name
        switch reason {
        case .injury:
            // Only the line that is used gets built.
            switch Int.random(in: 0..<6) {
            case 0: return ["\(o) cannot continue and is helped off. \(i) comes on in his place."]
            case 1: return ["Enforced change for \(c): the injured \(o) makes way for \(i)."]
            case 2: return ["\(i) replaces the injured \(o), who is helped down the tunnel."]
            case 3: return ["\(ol) is out of the game. \(i) gets the call from the bench."]
            case 4: return ["\(c) lose \(o) to injury. On comes \(i), with a few hurried instructions."]
            default: return ["\(i) comes on for \(o), who limps straight down the tunnel for treatment."]
            }
        case .fatigue:
            // Only the line that is used gets built.
            switch Int.random(in: 0..<7) {
            case 0: return ["\(o) has run himself into the ground and makes way for fresh legs: \(i) is on."]
            case 1: return ["Tired legs for \(o), who is replaced by \(i)."]
            case 2: return ["\(c) freshen things up: \(i) on for the weary \(o)."]
            case 3: return ["\(o) is out on his feet. \(i) replaces him."]
            case 4: return ["\(o) gets a warm hand from the crowd after a tireless shift. \(i) comes on."]
            case 5: return ["\(i) comes on to give \(c) some energy, with \(o) running on empty."]
            default: return ["\(o) is cramping up and comes off. \(i) is on."]
            }
        case .chasing:
            // Only the line that is used gets built.
            switch Int.random(in: 0..<6) {
            case 0: return ["\(c) need a goal. \(o) is sacrificed for another attacker, \(i)."]
            case 1: return ["All hands to the pumps for \(c): \(i) comes on, \(o) comes off."]
            case 2: return ["\(c) go for broke. \(i), an extra forward, replaces \(o)."]
            case 3: return ["\(i) is thrown on to chase the game. \(o) makes way."]
            case 4: return ["Attacking change from \(c): \(i) on for \(o). It's now or never."]
            default: return ["\(o) off, \(i) on, and \(c) are going to throw everything at this."]
            }
        case .protecting:
            // Only the line that is used gets built.
            switch Int.random(in: 0..<6) {
            case 0: return ["\(c) look to shut up shop: \(i) comes on to shore things up, \(o) makes way."]
            case 1: return ["\(i) on, \(o) off. \(c) are protecting what they have."]
            case 2: return ["A defensive change from \(c): \(i) replaces \(o) to see the game out."]
            case 3: return ["\(c) bring on \(i) for \(o). Clearly, they're happy with this scoreline."]
            case 4: return ["Time to batten down the hatches: \(i) comes on for \(o)."]
            default: return ["\(o) makes way for \(i), an extra body in front of the back four."]
            }
        case .booked:
            // Only the line that is used gets built.
            switch Int.random(in: 0..<5) {
            case 0: return ["\(o), on a yellow card and living dangerously, is taken off before he gets a second. \(i) replaces him."]
            case 1: return ["\(c) aren't taking any chances with the booked \(o). \(i) comes on."]
            case 2: return ["\(o) has been flirting with a second yellow. Off he comes, on goes \(i)."]
            case 3: return ["A sensible change: \(i) on for \(o), who was one tackle from an early bath."]
            default: return ["\(o) is withdrawn on a booking. \(i) takes his place."]
            }
        case .poorForm:
            // Only the line that is used gets built.
            switch Int.random(in: 0..<6) {
            case 0: return ["It hasn't been \(o)'s day, and the manager has seen enough. \(i) is on."]
            case 1: return ["\(o) is hooked. \(i) replaces him after a quiet afternoon."]
            case 2: return ["\(o) trudges off without a glance at the bench. \(i) is on."]
            case 3: return ["\(c) make a change: \(i) for the struggling \(o)."]
            case 4: return ["\(o) has been off the pace and makes way for \(i)."]
            default: return ["The manager has given \(o) long enough. On comes \(i)."]
            }
        case .tactical:
            // Only the line that is used gets built.
            switch Int.random(in: 0..<6) {
            case 0: return ["A tactical change for \(c): \(i) on, \(o) off."]
            case 1: return ["\(c) switch things around: \(i) replaces \(o)."]
            case 2: return ["\(i) comes on for \(o) as \(c) change shape."]
            case 3: return ["Rethink from the bench: \(o) off, \(i) on."]
            case 4: return ["\(i) is on for \(o), and \(c) look to change the pattern of the game."]
            default: return ["A like-for-like swap for \(c): \(i) replaces \(o)."]
            }
        case .manager:
            // Only the line that is used gets built.
            switch Int.random(in: 0..<6) {
            case 0: return ["The manager makes his move: \(i) comes on for \(o) with instructions from the touchline."]
            case 1: return ["\(i) replaces \(o). The manager has a long word with him before he goes on."]
            case 2: return ["Change for \(c): \(i) on, \(o) off."]
            case 3: return ["\(o) makes way, and \(i) jogs on with a slap on the back from the manager."]
            case 4: return ["\(i) comes on for \(o). Can he make a difference?"]
            default: return ["\(c)'s manager turns to his bench: \(i) for \(o)."]
            }
        }
    }

    // MARK: - Goals: the extras

    /// Credit for the provider.
    static func assistPraise(assister: Player, scorer: Player) -> [String] {
        quiet ? [""] : assistPraiseBase(assister: assister, scorer: scorer) + MoreLines.assistPraise(assister: assister, scorer: scorer) + EvenMoreLines.assistPraise(assister: assister, scorer: scorer)
    }

    static func assistPraiseBase(assister: Player, scorer: Player) -> [String] {
        let a = assister.fullName, al = assister.lastName, s = scorer.lastName
        // Only the line that is used gets built.
        switch Int.random(in: 0..<10) {
        case 0: return ["Take a bow, \(a). What a ball."]
        case 1: return ["The assist from \(a) deserves just as much credit."]
        case 2: return ["\(al) made that. Superb vision."]
        case 3: return ["\(s) will be buying \(al) dinner after that delivery."]
        case 4: return ["\(a) picked him out perfectly."]
        case 5: return ["Lovely work from \(a) in the build-up."]
        case 6: return ["\(a)'s pass took three defenders out of the game."]
        case 7: return ["\(al) with the assist, and it was a beauty."]
        case 8: return ["\(s) runs straight to \(al) to celebrate. He knows who to thank."]
        default: return ["That's \(al)'s doing as much as \(s)'s."]
        }
    }

    /// The scorer's celebration.
    static func celebration(scorer: Player, club: Club) -> [String] {
        quiet ? [""] : celebrationBase(scorer: scorer, club: club) + MoreLines.celebration(scorer: scorer, club: club) + EvenMoreLines.celebration(scorer: scorer, club: club)
            + GoalLinesHuge.celebrations(scorer: scorer, club: club)
    }

    static func celebrationBase(scorer: Player, club: Club) -> [String] {
        let s = scorer.fullName, l = scorer.lastName
        // Only the line that is used gets built.
        switch Int.random(in: 0..<15) {
        case 0: return ["\(l) wheels away, arms outstretched."]
        case 1: return ["\(s) sprints to the corner flag and slides on his knees."]
        case 2: return ["\(l) kisses the badge."]
        case 3: return ["\(s) points to the sky."]
        case 4: return ["\(l) is mobbed by his team-mates."]
        case 5: return ["\(s) leaps into the crowd!"]
        case 6: return ["A somersault from \(l)! That's how much it meant."]
        case 7: return ["\(s) stands still in front of the fans, soaking it in."]
        case 8: return ["\(l) runs to the bench and hugs the manager."]
        case 9: return ["\(s) does his trademark celebration."]
        case 10: return ["\(l) can't stop smiling as the team pile on top of him."]
        case 11: return ["\(s) shushes the crowd."]
        case 12: return ["\(l) holds up his shirt to the fans."]
        case 13: return ["\(s) is buried under a pile of bodies."]
        default: return ["\(l) beats his chest in front of the supporters."]
        }
    }

    /// How the keeper felt about it.
    static func keeperReaction(keeper name: String) -> [String] {
        quiet ? [""] : keeperReactionBase(keeper: name) + MoreLines.keeperReaction(keeper: name)
    }

    static func keeperReactionBase(keeper name: String) -> [String] {
        // "the keeper" starts a sentence here.
        let keeper = name.prefix(1).uppercased() + String(name.dropFirst())
        // Only the line that is used gets built.
        switch Int.random(in: 0..<9) {
        case 0: return ["\(keeper) had no chance."]
        case 1: return ["\(keeper) didn't move."]
        case 2: return ["\(keeper) got a touch, but not enough."]
        case 3: return ["\(keeper) will feel he could have done better."]
        case 4: return ["\(keeper) is left on the floor, punching the turf."]
        case 5: return ["\(keeper) was beaten all ends up."]
        case 6: return ["\(keeper) dived the right way, but it was too well placed."]
        case 7: return ["\(keeper) is screaming at his defenders."]
        default: return ["\(keeper) can only pick the ball out of the net."]
        }
    }

    // MARK: - The mood of the ground

    static func atmosphereExtra(home: Club, away: Club, minute: Int, homeGoals: Int, awayGoals: Int) -> [String] {
        quiet ? [""] : atmosphereExtraBase(home: home, away: away, minute: minute, homeGoals: homeGoals, awayGoals: awayGoals) + MoreLines.atmosphereExtra(home: home, away: away, minute: minute, homeGoals: homeGoals, awayGoals: awayGoals) + EvenMoreLines.atmosphereExtra(home: home, away: away, minute: minute, homeGoals: homeGoals, awayGoals: awayGoals)
    }

    static func atmosphereExtraBase(home: Club, away: Club, minute: Int, homeGoals: Int, awayGoals: Int) -> [String] {
        let h = home.name, a = away.name
        if minute <= 20 {
            return [
                "A scrappy start. Neither side has settled on the ball yet.",
                "\(a) are happy to sit deep and let \(h) have the ball in these early stages.",
                "The noise from the stands hasn't let up since kick-off.",
                "Early free kicks and plenty of fouls: this is going to be a battle.",
                "\(h) are probing down the flanks, looking for the early opening.",
                "Long balls from \(a) early on, trying to turn the \(h) defence.",
                "A lot of hit and hope so far. Somebody needs to get the ball down and play.",
                "\(a)'s fans are in fine voice in the corner of the ground."
            ]
        }
        if minute >= 75 {
            if homeGoals == awayGoals {
                return [
                    "Both managers are on the edge of their technical areas. Every decision is being argued.",
                    "One goal will surely win this. Who wants it more?",
                    "\(h) are pushing, but \(a) look dangerous every time they break.",
                    "Legs are tiring. Space is opening up all over the pitch.",
                    "The fourth official is getting an earful from both benches."
                ]
            }
            return [
                "The trailing side are throwing men forward. It's backs to the wall now.",
                "Every clearance is being cheered like a goal.",
                "The leaders are taking the ball into the corner at every opportunity.",
                "Fans are whistling for full time.",
                "Nerves are fraying. A long ball is hoisted into the box, and headed clear."
            ]
        }
        return [
            "A long spell of possession for \(h), but nothing is opening up.",
            "\(a) press high and force a hurried clearance.",
            "The game has settled into a rhythm now, a lot of it in midfield.",
            "Neither side is giving anything away. It's tight and tactical.",
            "\(h) switch the play from left to right, looking for a gap.",
            "A Mexican wave goes round the ground. The football has gone a little quiet.",
            "\(a)'s full-backs are pushing on. It's leaving gaps at the back.",
            "The referee is letting a lot go. Both sides are happy to get stuck in.",
            "\(h) try to play through the lines, but \(a) are compact.",
            "The ball is pinging around the middle of the park without either side taking control."
        ]
    }

    static func halfTime(home: Club, away: Club, homeGoals: Int, awayGoals: Int) -> [String] {
        quiet ? [""] : halfTimeBase(home: home, away: away, homeGoals: homeGoals, awayGoals: awayGoals) + MoreLines.halfTime(home: home, away: away, homeGoals: homeGoals, awayGoals: awayGoals)
    }

    static func halfTimeBase(home: Club, away: Club, homeGoals: Int, awayGoals: Int) -> [String] {
        let h = home.name, a = away.name
        if homeGoals == awayGoals && homeGoals == 0 {
            // Only the line that is used gets built.
            switch Int.random(in: 0..<4) {
            case 0: return ["Half-time, and it's goalless. A cagey 45 minutes; both managers will want more after the break."]
            case 1: return ["No goals at the break. Plenty of effort, very little end product."]
            case 2: return ["0-0 at half-time. Chances have been at a premium."]
            default: return ["The whistle goes for half-time with nothing to separate \(h) and \(a)."]
            }
        }
        if homeGoals == awayGoals {
            // Only the line that is used gets built.
            switch Int.random(in: 0..<4) {
            case 0: return ["An entertaining first half ends level at \(homeGoals)-\(awayGoals). This one is on a knife-edge."]
            case 1: return ["All square at the break, \(homeGoals)-\(awayGoals), after a lively half."]
            case 2: return ["\(h) and \(a) go in level at \(homeGoals)-\(awayGoals). Plenty to talk about in both dressing rooms."]
            default: return ["Half-time: honours even at \(homeGoals)-\(awayGoals)."]
            }
        }
        let leader = homeGoals > awayGoals ? h : a
        let trailer = homeGoals > awayGoals ? a : h
        let score = "\(max(homeGoals, awayGoals))-\(min(homeGoals, awayGoals))"
        // Only the line that is used gets built.
        switch Int.random(in: 0..<4) {
        case 0: return ["Half-time, and \(leader) lead \(score). \(trailer) need a response."]
        case 1: return ["\(leader) go in \(score) up. \(trailer)'s manager has some talking to do."]
        case 2: return ["The whistle goes with \(leader) \(score) ahead. A good half's work."]
        default: return ["\(score) to \(leader) at the break. \(trailer) have it all to do."]
        }
    }

    static func fullTime(home: Club, away: Club, homeGoals: Int, awayGoals: Int) -> [String] {
        quiet ? [""] : fullTimeBase(home: home, away: away, homeGoals: homeGoals, awayGoals: awayGoals) + MoreLines.fullTime(home: home, away: away, homeGoals: homeGoals, awayGoals: awayGoals)
    }

    static func fullTimeBase(home: Club, away: Club, homeGoals: Int, awayGoals: Int) -> [String] {
        let h = home.name, a = away.name
        if homeGoals == awayGoals {
            // Only the line that is used gets built.
            switch Int.random(in: 0..<4) {
            case 0: return ["Full time! Points shared after a hard-fought match. A draw is probably a fair result."]
            case 1: return ["The final whistle goes. \(h) and \(a) can't be separated."]
            case 2: return ["It ends level at \(homeGoals)-\(awayGoals). Both sides will feel they could have won it."]
            default: return ["Full time, \(homeGoals)-\(awayGoals). A point apiece."]
            }
        }
        let winner = homeGoals > awayGoals ? h : a
        let loser = homeGoals > awayGoals ? a : h
        let score = "\(max(homeGoals, awayGoals))-\(min(homeGoals, awayGoals))"
        let margin = abs(homeGoals - awayGoals)
        if margin >= 3 {
            // Only the line that is used gets built.
            switch Int.random(in: 0..<3) {
            case 0: return ["Full time, and a thrashing: \(winner) win \(score). \(loser) were never in it."]
            case 1: return ["\(winner) run riot! It finishes \(score)."]
            default: return ["A statement win for \(winner), \(score). \(loser) will want to forget this one quickly."]
            }
        }
        // Only the line that is used gets built.
        switch Int.random(in: 0..<4) {
        case 0: return ["Full time! \(winner) take the points with a \(score) win."]
        case 1: return ["The final whistle goes and \(winner) have done it, \(score)."]
        case 2: return ["\(winner) see it out to win \(score). \(loser) head home empty-handed."]
        default: return ["It finishes \(score) to \(winner). Job done."]
        }
    }
}
