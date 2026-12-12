//
//  GoalLinesHuge.swift
//  Touchline
//
//  A fourth pool of goal descriptions, plus a build-up opener that says
//  how the move began. The opener and the finish are drawn separately, so
//  the same finish reads differently from one goal to the next.
//

import Foundation

enum GoalLinesHuge {

    /// How the move started, for open-play finishes whose own line does not
    /// already say where the ball came from. Set pieces, counters, solo
    /// runs, presses and passing moves describe their own start, so they
    /// never get an opener (a "short corner" before a counter-attack made
    /// no sense). Every opener here is open play.
    static func buildUp(type: Commentary.GoalType, club: Club, opponent: Club, A: String) -> String {
        switch type {
        case .tapIn, .longRangeScreamer, .thunderousVolley, .deflectedStrike, .sideFootCurler,
             .oneOnOneFinish, .cutback, .nearPostFinish, .firstTimeFinish, .goalmouthScramble,
             .driveIntoBox, .reboundAfterSpill, .toweringHeader:
            break
        default:
            return ""
        }
        guard Double.random(in: 0..<1) < 0.4 else { return "" }
        let c = club.name, o = opponent.name
        return [
            "\(c) win it back high up the pitch. ",
            "The keeper rolls it out and \(c) play through the lines. ",
            "\(o) give the ball away cheaply in midfield. ",
            "A switch of play from left to right opens everything up. ",
            "\(A) wins a header in midfield and \(c) are away. ",
            "\(c) work it patiently across the back four, then go long. ",
            "A loose touch from one \(o) defender and \(c) pounce. ",
            "A clearance is headed straight back into the danger area. ",
            "\(A) drops deep to collect and turns in one movement. ",
            "\(c) recycle possession on the edge of the box. ",
            "A second ball drops kindly for \(c) after an aerial duel. ",
            "\(A) spots a run and plays it first time over the top. ",
            "A one-two on the edge of the area rips \(o) apart. ",
            "A diagonal ball finds a winger in acres of space. "
        ].randomElement()!
    }

    /// More ways to celebrate.
    static func celebrations(scorer: Player, club: Club) -> [String] {
        let l = scorer.lastName, c = club.name
        return ["\(l) sprints to the bench and leaps into the arms of the substitutes.",
                "\(l) points to the name on the back of his shirt.",
                "\(l) does a backflip in front of the \(c) supporters!",
                "\(l) kisses the badge and points to the crowd.",
                "\(l) stands still, arms folded, as his team-mates mob him.",
                "\(l) runs to the manager for a hug on the touchline.",
                "\(l) drops to his knees and looks up to the sky.",
                "\(l) grabs the corner flag and swings it round his head.",
                "\(l) and his team-mates break into a choreographed dance by the corner flag.",
                "\(l) puts a finger to his lips to silence the away fans.",
                "\(l) dedicates the goal to someone in the crowd, pointing up into the stand.",
                "\(l) is buried under a pile of \(c) shirts near the touchline.",
                "\(l) takes off his shirt and gets a yellow card for it. He doesn't care.",
                "\(l) salutes the \(c) end, which is bouncing.",
                "\(l) runs straight back to the centre circle with the ball. He wants more.",
                "\(l) slides on his knees and the \(c) fans spill onto the edge of the pitch."]
    }

    /// Said after a goal that makes it a thrashing (four or more ahead).
    static func thrashing(club: Club, opponent: Club, teamGoals: Int, oppGoals: Int) -> String {
        let c = club.name, o = opponent.name
        let score = "\(teamGoals)-\(oppGoals)"
        return ["This is a rout. \(c) lead \(score) and \(o) have no answers.",
                "\(score)! \(o) are being taken apart.",
                "It's a humiliation for \(o). \(score), and \(c) are not stopping.",
                "Some \(o) fans are already heading for the exits at \(score).",
                "\(c) smell blood. \(score), and they want more.",
                "The \(o) players can't look at each other. \(score).",
                "This will be talked about for years. \(c) lead \(score).",
                "Absolute carnage. \(score), and \(o)'s defence has disappeared.",
                "The scoreboard operator is busy tonight. \(score) to \(c).",
                "The \(o) bench sits with heads in hands. \(score).",
                "Is there any way back for \(o)? At \(score), surely not.",
                "The \(c) supporters are singing for more. \(score) and counting.",
                "One-way traffic. \(c) are \(score) up and cruising.",
                "\(o) have simply collapsed. \(score).",
                "Records could fall here. \(c) lead \(score)."].randomElement()!
    }

    /// Lines that fit any open-play goal.
    static func generic(type: Commentary.GoalType, S: String, A: String, K: String, club: Club, opponent: Club) -> [String] {
        switch type {
        case .clinicalPenalty, .curlingFreeKick, .glancingCornerHeader: return []
        default: break
        }
        let c = club.name, o = opponent.name
        return ["\(S) scores! \(K) is beaten and \(c) celebrate.",
                "It's in! \(S) finds the net and the \(c) bench is on its feet.",
                "\(S) makes no mistake. That's a finish full of confidence.",
                "\(o) were warned, and now they've been punished. \(S) scores.",
                "\(S) with the finish. \(A) with the work that made it.",
                "There it is! \(S) gets the goal his play deserved.",
                "\(K) gets a hand to it, but not enough. \(S) has scored.",
                "Calm as you like. \(S) picks his spot and \(K) has no chance.",
                "The \(o) defence are all over the place, and \(S) takes full advantage.",
                "\(S) was in the right place at the right time. Goal for \(c)!",
                "You give \(S) a chance like that, and he will bury it.",
                "\(S) strikes, \(K) dives, the net ripples. \(c) score.",
                "A goal made on the training ground. \(A) and \(S) combine perfectly.",
                "\(S) wheels away with his arms out. What a moment for him.",
                "\(o) appeal for offside, but the flag stays down. \(S) has scored.",
                "Quick feet, quick thinking, and \(S) has found the corner.",
                "The ball falls to \(S), and he doesn't need a second invitation.",
                "\(S) takes it in his stride and finishes beautifully.",
                "\(K) is left on the floor. \(S) has scored for \(c).",
                "\(S)! That's his goal, and he'll remember it for a long time."]
    }

    static func lines(type: Commentary.GoalType, S: String, s: String, A: String, a: String, from: String,
                      K: String, club: Club, opponent: Club) -> [String] {
        let c = club.name, o = opponent.name
        switch type {
        case .tapIn:
            return ["\(S) has the simple job and does it. \(a)'s low ball is turned in from four yards.",
                    "The ball skids across the six-yard box and \(S) is the only one who gambles. He stabs it in.",
                    "\(K) palms the cross straight to \(S), who cannot miss from there.",
                    "\(S) peels away from the centre-back and meets \(a)'s cut-back with the outside of his boot.",
                    "It takes a nick off a defender and drops to \(S) at the far post. Tap-in.",
                    "\(S) slides in at the back stick to convert \(a)'s fizzing delivery.",
                    "Every \(o) defender watches the ball. \(S) watches the space, and walks it into the net.",
                    "Poacher's instinct from \(S). He is a yard quicker than everyone to \(a)'s centre."]
        case .toweringHeader:
            return ["\(S) climbs above his marker and thumps \(a)'s cross down and past \(K).",
                    "Hang time! \(S) waits in the air and heads it firmly into the corner.",
                    "\(a) hangs it up at the far post and \(S) attacks it with his forehead. Goal.",
                    "\(S) backs into the defender, jumps, and powers the header in off the bar.",
                    "A towering header from \(S). The \(o) centre-backs were nowhere near him.",
                    "\(S) meets \(a)'s cross at the penalty spot and buries it with a downward header.",
                    "That's power. \(S) heads \(a)'s delivery so hard that \(K) never moves his feet.",
                    "\(S) gets in front of his man at the near post and glances a firm header into the far corner."]
        case .longRangeScreamer:
            return ["\(S) lets it bounce once and lashes it from 30 yards. It flies into the top corner!",
                    "Pure power from \(S). The shot from distance swerves twice and beats \(K) at his near post.",
                    "The \(o) midfield backs off, and \(S) punishes them with a rising drive into the roof of the net.",
                    "\(S) cuts inside onto his stronger foot and bends one from 25 yards into the far corner.",
                    "A screamer! \(S) catches it on the half-volley from outside the box and \(K) is beaten all ends up.",
                    "\(S) shapes to cross, then shoots from distance. It dips over \(K) and into the net.",
                    "The ball sits up for \(S) 28 yards out. He takes aim and it flies in off the post.",
                    "That will be on every highlights reel tonight. \(S) from distance, into the top corner."]
        case .clinicalPenalty:
            return ["\(S) sends \(K) to his right and passes it into the left corner.",
                    "\(S) goes high and hard. \(K) gets a fingertip on it, but it is in.",
                    "A slow run-up, a glance at the keeper, and \(S) slots it bottom corner.",
                    "\(S) strikes the penalty with the inside of his foot, low and firm, beyond \(K).",
                    "No hesitation. \(S) blasts it down the middle as \(K) dives to his left.",
                    "\(K) tries to put him off by delaying, but \(S) scores calmly anyway.",
                    "\(S) picks his spot early and hits it there. The ball nestles in the side netting.",
                    "Ice in his veins. \(S) waits for \(K) to move and rolls it the other way."]
        case .curlingFreeKick:
            return ["\(S) curls the free kick round the end of the wall and in off the inside of the post.",
                    "The wall jumps, and \(S) drills the free kick underneath it. Clever!",
                    "\(S) strikes the free kick with the laces and it dips late under the crossbar.",
                    "From 22 yards, \(S) bends the free kick into the corner \(K) was guarding. Still too good.",
                    "\(S) stands over it, takes four steps back and whips it into the top corner.",
                    "That's a dead-ball specialist. \(S) puts the free kick exactly where he wanted it.",
                    "\(K) shifts one step to his left, and \(S) curls the free kick into the space he left.",
                    "The free kick hits the bar, comes down over the line, and the goal is given. \(S) scores!"]
        case .soloRun:
            return ["\(S) takes on the \(o) defence by himself. He beats three men and finishes into the corner.",
                    "From his own half, \(S) runs and runs. Nobody can stop him, and he slips it past \(K).",
                    "\(S) nutmegs one, spins round another and fires home. An individual masterpiece.",
                    "Pace, balance and a cool head. \(S) runs the length of the pitch and scores.",
                    "\(S) rides two tackles, steps inside a third, and passes it into the bottom corner.",
                    "That is one of the great solo goals. \(S) does it all himself.",
                    "\(S) keeps the ball glued to his feet through a crowd of \(o) shirts and slots home.",
                    "\(S) wins it, keeps running, and finishes with a dink over \(K). Breathtaking."]
        case .reboundAfterSpill:
            return ["\(K) gets down to the first shot but can't hold it. \(S) reacts first and scores.",
                    "The shot comes back off the post and \(S) follows in to tuck away the rebound.",
                    "\(K) can only parry into the six-yard box, and \(S) knocks in the loose ball.",
                    "Second time lucky for \(S). His first shot is blocked, the second hits the net.",
                    "\(K) fumbles a routine save, and \(S) is on it like a flash.",
                    "A goalmouth ricochet falls to \(S), who rams it into the roof of the net.",
                    "\(S) never stopped running after his first effort, and he gets his reward.",
                    "The rebound sits up kindly, and \(S) volleys it straight back past \(K)."]
        case .glancingCornerHeader:
            return ["The corner is swung in and \(S) gets a flick on it. It glances past \(K) into the far corner.",
                    "\(S) attacks the near post from the corner and flicks it in off his temple.",
                    "\(a) curls the corner to the six-yard line and \(S) glances it in.",
                    "\(o)'s zonal marking leaves a gap, and \(S) steps into it to head the corner home.",
                    "Set-piece routine from \(c). \(S) makes a late run and glances the corner in.",
                    "\(S) loses his marker with a fake run and heads the corner into the corner of the net.",
                    "The corner is flicked on, and \(S) glances it in from the edge of the six-yard box.",
                    "Just a touch from \(S) on the corner, but it is enough to divert it past \(K)."]
        case .cheekyChip:
            return ["\(K) comes charging out, and \(S) clips it gently over him into the empty net.",
                    "A delicate scoop from \(S). The ball floats over \(K) and drops just under the bar.",
                    "\(S) lifts it over the advancing \(K) with the outside of his boot. Lovely.",
                    "Through on goal, \(S) waits for \(K) to go down and chips it over him.",
                    "The chip is perfectly weighted. \(S) makes \(K) look silly.",
                    "\(S) dinks it over \(K) and it bounces into the net. The \(o) fans can't believe it.",
                    "A chip of real class from \(S), after \(a) releases him with a lovely pass.",
                    "\(S) sees the keeper off his line and lobs it in from the edge of the box."]
        case .thunderousVolley:
            return ["\(S) meets the cross on the full volley and the ball is in the net before \(K) can blink.",
                    "A clearance drops from the sky and \(S) volleys it straight back into the top corner.",
                    "\(S) leans back, keeps it down and fires the volley across \(K) into the far corner.",
                    "That's an outrageous volley. \(S) connects perfectly with \(a)'s lofted pass.",
                    "Side-on, airborne, unstoppable. \(S) with a scissor volley into the net.",
                    "\(S) hits it first time on the volley from 18 yards. What a sound off his boot!",
                    "The ball comes over his shoulder and \(S) volleys it in without letting it drop.",
                    "\(a) chips it into the box and \(S) smashes a volley into the roof of the net."]
        case .deflectedStrike:
            return ["\(S) shoots, it flicks off a defender's heel and loops over \(K).",
                    "A big deflection off one \(o) defender sends the ball spinning past \(K). \(S) claims it.",
                    "\(K) had it covered until it took a nick off the defender. \(S) scores.",
                    "\(S)'s shot is going wide, but it clips a defender and changes direction into the net.",
                    "Fortune favours \(c). \(S)'s effort deflects in off one \(o) defender.",
                    "\(S) tries his luck from the edge. A deflection takes it away from \(K).",
                    "The ball ricochets off two bodies and in. \(S) will take it as his goal.",
                    "\(S)'s strike balloons off a defender and drops in under the bar."]
        case .counterAttackBreakaway:
            return ["\(o) commit men forward, and \(c) hit them on the break. \(S) finishes it off.",
                    "From defending a corner to scoring in 12 seconds. \(S) rounds off a lightning counter.",
                    "\(A) carries it 50 yards on the break and slides in \(S), who scores.",
                    "Three against two on the break, and \(S) makes the right choice. He shoots and scores.",
                    "\(c) break with pace and numbers, and \(S) finishes the move clinically.",
                    "A textbook counter-attack. \(A) releases \(S), who races clear and scores.",
                    "\(o) were caught with everyone upfield, and \(S) runs clean through to punish them.",
                    "\(S) sprints from halfway onto \(a)'s pass and beats \(K) one on one."]
        case .divingHeader:
            return ["\(S) dives in among the boots and heads \(a)'s low cross into the net.",
                    "Brave from \(S)! He throws himself at the cross and heads it past \(K).",
                    "\(S) launches himself full length and heads in the low ball\(from).",
                    "A low cross and a flying header from \(S). What a finish.",
                    "\(S) gets in front of the defender with a diving header at the near post.",
                    "\(S) stoops low to head in, risking a boot in the face. Courage rewarded.",
                    "Horizontal in the air, \(S) heads \(a)'s cross into the bottom corner.",
                    "A diving header from \(S) at the back post. The \(c) fans go wild."]
        case .sideFootCurler:
            return ["\(S) opens up his body and curls it into the far top corner.",
                    "\(S) cuts in from the left and side-foots it with lovely bend past \(K).",
                    "A curler from the edge of the box. \(S) places it beyond the keeper's dive.",
                    "\(S) bends it round the defender and inside the far post. Placement beats power.",
                    "The trademark curler. \(S) has scored this goal a hundred times in training.",
                    "\(S) shapes the ball into the corner with the inside of his foot.",
                    "\(K) is at full stretch, but \(S)'s curler is too good.",
                    "\(S) takes one touch to the side and curls it in from 20 yards."]
        case .oneOnOneFinish:
            return ["\(S) is through on goal, keeps his nerve and slides it under \(K).",
                    "One on one with \(K), \(S) goes round him and taps into the empty net.",
                    "\(A) plays a perfect through ball and \(S) finishes coolly at the near post.",
                    "\(S) runs through, sizes up \(K), and passes it into the far corner.",
                    "The offside flag stays down, and \(S) is through. He doesn't miss.",
                    "\(S) beats the offside trap and finishes low past \(K).",
                    "Clean through, \(S) shoots across \(K) into the corner. Clinical.",
                    "\(S) shapes to shoot, \(K) goes down early, and \(S) lifts it over him."]
        case .bicycleKick:
            return ["\(S) launches himself into the air and hits an overhead kick past \(K). Sensational!",
                    "An acrobatic bicycle kick from \(S)! That is the goal of the season!",
                    "\(S) with his back to goal, flips over and finds the top corner with a bicycle kick.",
                    "The cross is behind him, so \(S) goes overhead. It flies into the net!",
                    "Spectacular! \(S) scores with an overhead kick that will be replayed for years.",
                    "\(S) meets \(a)'s cross with a perfect bicycle kick. \(K) is left stunned.",
                    "Overhead kick from \(S)! Even the \(o) fans are applauding.",
                    "\(S) defies gravity with a bicycle kick into the bottom corner."]
        case .cutback:
            return ["\(A) cuts back from the byline and \(S) finishes from the penalty spot.",
                    "The cutback finds \(S) unmarked, and he sweeps it into the corner.",
                    "\(a) reaches the byline and pulls it back. \(S) rifles it into the net.",
                    "A perfect cutback from \(A) and an even better finish from \(S).",
                    "\(S) arrives late at the edge of the box and drills \(a)'s cutback home.",
                    "\(o) all retreat to the goal line, and \(S) is unmarked for the cutback.",
                    "\(A) beats his man to the byline and finds \(S) with a low cutback. Goal.",
                    "\(S) waits at the penalty spot for the cutback and finishes first time."]
        case .nearPostFinish:
            return ["\(S) goes near post, low and hard, and beats \(K) where he should have been.",
                    "\(S) fires it in at the near post. \(K) will be disappointed.",
                    "Near post, top corner! \(S) finds the only gap there was.",
                    "\(K) shades to his far post, and \(S) punishes him at the near post.",
                    "\(S) whips it in at the near post from a tight angle.",
                    "A clever finish from \(S), squeezed in between \(K) and the near post.",
                    "\(S) slams it in at the near post from \(a)'s low pass.",
                    "From a narrow angle, \(S) drives it in at the near post."]
        case .nutmegKeeper:
            return ["\(S) slides it through \(K)'s legs. Embarrassing for the keeper.",
                    "Through the keeper's legs! \(S) finishes with a nutmeg on \(K).",
                    "\(K) spreads himself, and \(S) rolls it between his legs into the net.",
                    "A cheeky nutmeg on the goalkeeper from \(S). \(K) is red with embarrassment.",
                    "\(S) waits for \(K) to open his legs and pokes it through. Clever.",
                    "\(S) goes through the keeper's legs from close range. Ruthless.",
                    "The keeper dives, his legs part, and \(S) slots it through them.",
                    "\(S) nutmegs \(K) and turns away grinning. The \(o) defenders can only stare."]
        case .firstTimeFinish:
            return ["\(S) meets \(a)'s pass first time and it flies into the corner.",
                    "No touch needed. \(S) sweeps it home first time from the edge of the box.",
                    "\(A) lays it off and \(S) hits it first time past \(K).",
                    "\(S) strikes it on the run, first time, into the bottom corner.",
                    "\(S) lets the ball run across his body and hits it first time into the net.",
                    "A one-touch finish from \(S) after a lovely move from \(c).",
                    "\(a)'s pass is right in his stride, and \(S) slots it first time.",
                    "\(S) hits it first time and \(K) is beaten before he can set himself."]
        case .goalmouthScramble:
            return ["A goalmouth scramble, and \(S) forces it over the line through a forest of legs.",
                    "The ball pings around the six-yard box and \(S) finally toe-pokes it in.",
                    "Chaos in the \(o) box! Three blocks, then \(S) bundles it in.",
                    "\(K) saves, a defender blocks, and \(S) prods in at the third attempt.",
                    "It's not pretty, but \(S) scrambles it over the line.",
                    "Bodies everywhere in the six-yard box, and \(S) gets the final touch.",
                    "\(o) can't clear their lines, and \(S) jabs it in from close range.",
                    "A messy goal, but \(S) won't care. He forces it in off his knee."]
        case .pressingTurnover:
            return ["\(S) presses the defender, wins the ball and slots it past \(K).",
                    "\(o) try to play out from the back, \(S) steals it, and scores.",
                    "High press, turnover, goal. \(S) punishes the \(o) defence.",
                    "\(S) chases a lost cause, nicks it off \(K)'s toes and scores.",
                    "The \(o) centre-back dawdles on the ball, and \(S) robs him and finishes.",
                    "\(c)'s press forces the error, and \(S) is there to finish.",
                    "\(S) closes down the full-back, wins it, and fires in from the angle.",
                    "A blind pass across the back, and \(S) intercepts it and scores."]
        case .backheelFlick:
            return ["\(S) flicks it in with his heel. That is pure class!",
                    "A backheel from \(S) diverts \(a)'s shot past \(K).",
                    "\(S) has his back to goal, so he backheels it in. Outrageous.",
                    "The audacity! \(S) scores with a flick of the heel from six yards.",
                    "\(S) redirects \(a)'s low cross with his heel into the far corner.",
                    "A backheel from \(S) that sneaks through \(K)'s legs.",
                    "\(S) cheekily backheels it home. \(o) can't believe it.",
                    "With his back to goal, \(S) improvises with a backheel and it goes in."]
        case .overlapCross:
            return ["\(A) overlaps down the flank and crosses for \(S) to finish.",
                    "The full-back bombs on, crosses low, and \(S) slides it in.",
                    "\(a) gets in behind on the overlap and finds \(S) with an early cross.",
                    "Overlapping run, whipped cross, and \(S) heads it home.",
                    "\(A) overlaps and swings it in. \(S) gets across his marker to score.",
                    "\(c) work the overlap perfectly, and \(S) finishes \(a)'s cross.",
                    "\(a) arrives on the overlap and delivers a cross that \(S) can't miss.",
                    "Down the wing on the overlap, \(A) crosses, and \(S) volleys it in."]
        case .lobFromDistance:
            return ["\(S) sees \(K) off his line and lobs him from 40 yards!",
                    "From the halfway line! \(S) lobs \(K), who can't get back.",
                    "\(K) is caught out, and \(S) chips it in from distance.",
                    "\(S) spots \(K) off his line and floats it into the net from 35 yards.",
                    "An audacious lob from \(S)! It drops over \(K) and in.",
                    "\(S) looks up and lobs \(K) from distance. A goal of the season contender.",
                    "From the centre circle, \(S) chips \(K). What vision!",
                    "\(S) lifts it over the stranded \(K) from 40 yards. Genius."]
        case .tikiTakaMove:
            return ["\(c) pass it around \(o) for a minute, then \(S) finishes the move.",
                    "One-touch passing from \(c) cuts \(o) open, and \(S) scores.",
                    "Twenty-five passes, and \(S) puts the finishing touch to a lovely team goal.",
                    "\(c) keep the ball, move \(o) around, and \(S) slots in the final pass.",
                    "A team goal of real quality, finished by \(S). Every player touched the ball.",
                    "Pass, move, pass, goal. \(S) completes a passing move of real beauty.",
                    "\(c) play one-twos all the way up the pitch. \(S) finishes it off.",
                    "\(o) can't get near the ball. \(c) pass and pass until \(S) scores."]
        case .driveIntoBox:
            return ["\(S) drives into the box and smashes it past \(K).",
                    "\(S) carries it into the area, beats one man, and fires in.",
                    "Power and pace from \(S), who drives through the middle and scores.",
                    "\(S) drives at the \(o) defence, and they back off. He shoots and scores.",
                    "Into the box goes \(S), and he finishes low into the corner.",
                    "\(S) bursts into the penalty area and slams it home.",
                    "\(S) muscles past a defender in the box and drills it in.",
                    "A powerful run from \(S) ends with the ball in the back of the net."]
        }
    }
}
