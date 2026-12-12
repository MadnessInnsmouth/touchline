//
//  GoalLinesExtra.swift
//  Touchline
//
//  Yet more ways of telling each kind of goal.
//

import Foundation

enum GoalLinesExtra {

    static func lines(type: Commentary.GoalType, S: String, s: String, A: String, a: String, from: String,
                      K: String, club: Club, opponent: Club) -> [String] {
        let c = club.name, o = opponent.name
        switch type {
        case .tapIn:
            return ["\(S) couldn't miss. \(A)'s cross took out every defender and \(s) slid it in at the far post.",
                    "Scruffy, but they all count. \(S) bundles it over the line from a yard out.",
                    "\(A) squares it, and \(S) is left with the easiest finish of his career."]
        case .toweringHeader:
            return ["\(S) rises like a salmon and powers \(a)'s cross into the net.",
                    "That's a header any centre-forward would be proud of. \(S) bullets it past \(K).",
                    "\(A) delivers, and \(S) gets above everyone to nod it home."]
        case .longRangeScreamer:
            return ["\(S) lets fly from distance and it rockets into the top corner. \(K) didn't even dive.",
                    "Oh, that is special! \(S) hits it from 30 yards and it never gets more than a foot off the ground before nestling in the corner.",
                    "Nobody closes \(S) down, so he shoots. And what a shot. It's in off the underside of the bar!",
                    "A thunderbolt from \(S)! The net is still shaking."]
        case .clinicalPenalty:
            return ["\(S) steps up and sends \(K) the wrong way. Calmness itself.",
                    "\(S) waits for \(K) to commit and rolls the penalty into the opposite corner.",
                    "High into the net from the spot. \(S) makes no mistake."]
        case .curlingFreeKick:
            return ["\(S) curls the free kick over the wall and into the top corner. Sublime.",
                    "Free kick, \(S), goal. He makes it look so easy.",
                    "\(S) bends it round the wall and \(K) can only watch it dip into the net."]
        case .soloRun:
            return ["\(S) picks the ball up on halfway and just keeps running. Past one, past two, past \(K)! What a goal!",
                    "Nobody can get near \(S)! He dances through the \(o) defence and slots it in.",
                    "A slalom through the middle from \(S), finished with a cool side-foot into the corner.",
                    "\(S) takes on the whole \(o) team and wins. Remarkable individual goal."]
        case .reboundAfterSpill:
            return ["\(K) can only parry it, and \(S) is first to the rebound.",
                    "The first shot is saved, but \(S) follows up to smash in the loose ball.",
                    "\(K) spills it, and \(S) pounces like a cat."]
        case .glancingCornerHeader:
            return ["The corner is whipped in and \(S) glances it into the far corner.",
                    "\(S) peels off his marker at the near post and flicks the corner past \(K).",
                    "From the corner, \(S) gets the faintest of touches and it's in!"]
        case .cheekyChip:
            return ["\(K) rushes out, and \(S) dinks it over him. Cheeky!",
                    "The audacity! \(S) chips \(K) from the edge of the box.",
                    "\(S) spots \(K) off his line and lofts it over him into the net."]
        case .thunderousVolley:
            return ["\(S) meets it on the volley and it flies past \(K) like a missile!",
                    "The ball drops from the sky, and \(S) hits it first time. Unbelievable technique.",
                    "Volley! \(S) catches it perfectly and the net bulges."]
        case .deflectedStrike:
            return ["\(S)'s shot takes a wicked deflection off a defender and wrong-foots \(K).",
                    "Lucky? Maybe. But \(S) won't care: his shot loops in off a defender.",
                    "The deflection does for \(K), and \(S) wheels away to celebrate."]
        case .counterAttackBreakaway:
            return ["\(o) had a corner ten seconds ago, and now it's in their net! \(S) finishes a lightning break.",
                    "\(c) break at speed. \(A) feeds \(S), who finishes coolly.",
                    "Devastating counter-attack: three passes, and \(S) is slotting it past \(K)."]
        case .divingHeader:
            return ["\(S) throws himself at \(a)'s low cross and heads it in. Brave and brilliant.",
                    "A full-length diving header from \(S)! What commitment.",
                    "\(S) launches himself horizontally to meet the cross\(from). Spectacular."]
        case .sideFootCurler:
            return ["\(S) opens his body and curls it into the far corner. Textbook.",
                    "A trademark finish from \(S): cut inside, curl it, goal.",
                    "\(S) side-foots it with plenty of bend, beyond the dive of \(K)."]
        case .oneOnOneFinish:
            return ["\(S) is clean through, one on one with \(K), and he keeps his cool to finish.",
                    "\(A) slips \(S) in, and he rounds \(K) to score.",
                    "\(S) takes his time, looks up, and slots it past the onrushing \(K)."]
        case .bicycleKick:
            return ["AN OVERHEAD KICK! \(S) has scored one of the goals of the season!",
                    "\(S) with his back to goal, throws himself into the air, and bicycle-kicks it in! Incredible!",
                    "You will not see a better goal than that. \(S) with an acrobatic overhead kick!"]
        case .cutback:
            return ["\(A) gets to the byline and cuts it back for \(S), who sweeps it home.",
                    "The cutback is perfect, and \(S) arrives late to finish.",
                    "\(a) pulls it back, and \(S) doesn't miss from twelve yards."]
        case .nearPostFinish:
            return ["\(S) attacks the near post and flicks it past \(K).",
                    "Near post, low and hard. \(S) beats \(K) at his own post.",
                    "\(S) finds the tiniest gap between \(K) and the post."]
        case .nutmegKeeper:
            return ["Through the legs of \(K)! \(S) shows no mercy.",
                    "\(S) nutmegs \(K). That one will hurt the keeper's pride.",
                    "\(K) spreads himself, and \(S) slides it straight between his legs."]
        case .firstTimeFinish:
            return ["No touch needed. \(S) hits \(a)'s pass first time into the corner.",
                    "\(S) sweeps it in first time. Instinctive finishing.",
                    "One touch, one goal. \(S) at his ruthless best."]
        case .goalmouthScramble:
            return ["Absolute chaos in the box, and somehow \(S) forces it over the line!",
                    "Pinball in the six-yard box! It falls to \(S), who prods it in.",
                    "Bodies everywhere, blocks, rebounds, and finally \(S) scrambles it home."]
        case .pressingTurnover:
            return ["\(S) hunts down the defender, nicks the ball, and scores. Pressing pays off!",
                    "\(o) dither at the back, \(S) steals it, and punishes them.",
                    "A dreadful pass out from the back, and \(S) intercepts and finishes."]
        case .backheelFlick:
            return ["A backheel! \(S) flicks it past \(K) with the cheekiest of finishes.",
                    "\(S) doesn't even look. A backheel into the corner. Outrageous.",
                    "The flick from \(S) catches \(K) completely by surprise."]
        case .overlapCross:
            return ["The overlap from \(A) creates the space, the cross is perfect, and \(S) finishes.",
                    "\(a) bombs on down the flank and finds \(S), who makes no mistake.",
                    "Overlapping full-back, early cross, \(S) scores. Simple, effective football."]
        case .lobFromDistance:
            return ["\(S) spots \(K) off his line and lobs him from 40 yards!",
                    "From near halfway! \(S) chips \(K), who scrambles back in vain.",
                    "Audacious from \(S): a lob from distance that drops under the bar."]
        case .tikiTakaMove:
            return ["Twenty passes, and the last one is from \(S) into the net. Beautiful football from \(c).",
                    "\(c) keep the ball for an age, then cut \(o) open. \(S) finishes the move.",
                    "One-twos all the way up the pitch, and \(S) puts the finishing touch to a team goal of real quality."]
        case .driveIntoBox:
            return ["\(S) drives into the box, shrugs off a challenge, and fires past \(K).",
                    "Power and pace from \(S): into the area and a low finish into the corner.",
                    "\(S) muscles his way past two defenders and smashes it in."]
        }
    }
}
