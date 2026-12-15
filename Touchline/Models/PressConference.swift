//
//  PressConference.swift
//  Touchline
//
//  The full big-match press conference. Questions come from what happened:
//  the scoreline, a comeback, a late winner, a red card, an injury, a
//  hat-trick, the table, the derby, Europe, the cup run, transfer rumours and
//  the other manager's words. Five reporters each ask one, and every question
//  has its own three answers with their own consequences.
//

import Foundation

/// What an answer does to the squad, one player or the board.
public enum PressEffect: Hashable {
    case squadLift
    case squadSting
    case playerLift(UUID)
    case playerSting(UUID)
    case board(Int)
}

public struct PressAnswer: Identifiable, Hashable {
    public let id: Int
    public let tone: PressTone
    /// The manager's words, shown on the button.
    public let says: String
    /// What happens next, shown after answering.
    public let reaction: String
    public let effects: [PressEffect]
}

public struct PressQuestionItem: Identifiable, Hashable {
    public let id: String
    public let text: String
    public let answers: [PressAnswer]
}

extension GameState {

    /// Builds the conference for a big match: an opening question about the
    /// result and up to four more from the match and the season. The same
    /// match always gives the same questions.
    public func pressConferenceQuestions(for fixture: Fixture) -> [PressQuestionItem] {
        guard let uid = userClubId, let result = fixture.result, let club = userClub,
              let opponentId = fixture.opponentId(for: uid) else { return [] }
        var rng = SeededGenerator(seed: UInt64(fixture.id.uuidString.hashValueStable))
        let opp = clubName(for: opponentId)
        let oppManager = self.club(withId: opponentId)?.manager ?? "their manager"
        let isHome = fixture.homeClubId == uid
        let gf = isHome ? result.playedHomeGoals : result.playedAwayGoals
        let ga = isHome ? result.playedAwayGoals : result.playedHomeGoals
        let outcome = result.outcomeLetter(for: uid)
        let margin = abs(gf - ga)
        let derby = rivalry(between: uid, and: opponentId)?.name
        let squad = Dictionary(club.players.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        func name(_ id: UUID?) -> Player? { id.flatMap { squad[$0] } }

        let events = result.events
        let ourGoals = events.filter { ($0.type == .goal || $0.type == .penalty) && $0.clubId == uid }
        let theirGoals = events.filter { ($0.type == .goal || $0.type == .penalty) && $0.clubId == opponentId }
        let lastGoal = (ourGoals + theirGoals).max(by: { $0.minute < $1.minute })

        // Were we behind at any point?
        var trailed = false
        var running = 0
        for e in (ourGoals + theirGoals).sorted(by: { $0.minute < $1.minute }) {
            running += e.clubId == uid ? 1 : -1
            if running < 0 { trailed = true }
        }

        // What kind of match this was: a league game earns points and moves
        // the table; a cup tie, a play-off or a European night does not.
        let isLeagueGame = !fixture.isCupTie && !fixture.isEuropean
        let isPlayOff = fixture.competition.hasSuffix(Self.playOffSuffix)
        let isFirstLeg = fixture.cupRound == Self.playOffFirstLeg
        let isFinal = fixture.cupRound == "Final"
        let isDomesticKnockout = fixture.isCupTie && !fixture.isEuropean
        // Who went through: the match winner, or over two legs the aggregate.
        let wonTie: Bool = {
            guard fixture.cupRound == Self.playOffSecondLeg,
                  let first = season.fixtures.first(where: {
                      $0.competition == fixture.competition && $0.cupRound == Self.playOffFirstLeg
                          && $0.homeClubId == fixture.awayClubId && $0.awayClubId == fixture.homeClubId
                  })?.result else { return fixture.winnerClubId == uid }
            let firstFor = isHome ? first.awayGoals : first.homeGoals
            let firstAgainst = isHome ? first.homeGoals : first.awayGoals
            let total = gf + firstFor, against = ga + firstAgainst
            if total != against { return total > against }
            return result.shootoutWinnerClubId == uid
        }()
        let tieRound = fixture.cupRound == Self.playOffSecondLeg ? "semi-final" : fixture.cupRound?.lowercased()
        let noPoints = !isLeagueGame

        var questions: [(priority: Int, item: PressQuestionItem)] = []
        func add(_ priority: Int, _ id: String, _ text: String, _ answers: [PressAnswer]) {
            questions.append((priority, PressQuestionItem(id: id, text: text, answers: answers)))
        }
        func ans(_ i: Int, _ tone: PressTone, _ says: String, _ reaction: String, _ effects: [PressEffect] = []) -> PressAnswer {
            PressAnswer(id: i, tone: tone, says: says, reaction: reaction, effects: effects)
        }

        // MARK: The opening question: the result.
        let opener: PressQuestionItem
        if let shootout = result.shootout {
            let ours = isHome ? shootout.home : shootout.away
            let theirs = isHome ? shootout.away : shootout.home
            if outcome == "W" {
                opener = PressQuestionItem(id: "open", text: "Through \(ours)-\(theirs) on penalties. How were your nerves during the shootout?", answers: [
                    ans(0, .praise, "Shredded, honestly. But the lads who stepped up were brave. That takes real character.", "The penalty takers are named in every report. The squad are buzzing.", [.squadLift]),
                    ans(1, .demand, "We should never have needed penalties. We had enough chances to win it in normal time.", "A sharp answer. The forwards who missed chances know it was aimed at them.", [.squadSting, .board(2)]),
                    ans(2, .deflect, "We practise them every week. Today it paid off. That's all there is to it.", "The press write that the club prepared properly. Nobody argues.")
                ])
            } else {
                opener = PressQuestionItem(id: "open", text: "Out on penalties, \(ours)-\(theirs). Is a shootout just a lottery?", answers: [
                    ans(0, .praise, "It's cruel. My players gave everything for 120 minutes and they deserved better.", "The players appreciate the support. The board would have preferred a win.", [.squadLift, .board(-2)]),
                    ans(1, .demand, "No, it's a skill. We practised, and we still missed. That's on us.", "An honest verdict. The takers who missed take it hard.", [.squadSting, .board(1)]),
                    ans(2, .deflect, "It's part of the game. We'll learn from it and move on.", "A calm answer. The headlines focus on the shootout itself.")
                ])
            }
        } else if isFirstLeg && !fixture.isEuropean {
            let lead = gf - ga
            let text = lead > 0 ? "A \(gf)-\(ga) first-leg lead over \(opp). Is the tie over?"
                : lead < 0 ? "Beaten \(gf)-\(ga) in the first leg. Can you turn it around in the second?"
                : "\(gf)-\(ga) after the first leg. Who has the advantage now?"
            opener = PressQuestionItem(id: "open", text: text, answers: [
                ans(0, .praise, lead >= 0 ? "We're in a great position, and the players earned it tonight." : "Absolutely. It's only half time in this tie, and I believe in this group.",
                    "The dressing room believes. The second leg is all anyone talks about.", [.squadLift]),
                ans(1, .demand, lead > 0 ? "Nothing is won yet. If we relax for one second, they'll punish us." : "We have to be far better in the second leg. Tonight wasn't good enough.",
                    "The players know the job is only half done.", [.squadSting, .board(1)]),
                ans(2, .deflect, "It's half time in the tie. We'll talk properly after the second leg.", "A calm answer. Everyone waits for the return game.")
            ])
        } else if outcome == "W" && margin >= 3 {
            opener = PressQuestionItem(id: "open", text: "\(gf)-\(ga) against \(opp). Is that the most complete performance since you arrived?", answers: [
                ans(0, .praise, "It might be. Every single player was outstanding today, from the keeper to the front line.", "The dressing room is jubilant. The players feel ten feet tall.", [.squadLift]),
                ans(1, .demand, "We were good, but we switched off a couple of times. Better teams will punish that.", "Even after a thrashing you want more. The board like the hunger.", [.board(2)]),
                ans(2, .deflect, noPoints ? "A win is a win. We're through, and that's all that matters tonight." : "It's three points, the same as a 1-0. We go again next week.", "The reporters wanted more, but you kept everyone's feet on the ground.")
            ])
        } else if outcome == "W" && trailed {
            opener = PressQuestionItem(id: "open", text: "You were behind and came back to beat \(opp). What changed?", answers: [
                ans(0, .praise, "The character. Nobody dropped their head. That comeback came from the players, not me.", "The squad's spirit is the story of the night. Morale soars.", [.squadLift]),
                ans(1, .demand, "We shouldn't have been behind in the first place. The first half wasn't good enough.", "The players know the comeback has not hidden the slow start.", [.squadSting, .board(2)]),
                ans(2, .deflect, "A few tactical tweaks at the break. It worked. That's football.", "The pundits credit your changes. The board take note.", [.board(1)])
            ])
        } else if outcome == "W", let last = lastGoal, last.clubId == uid, last.minute >= 85, margin == 1 {
            let scorer = name(last.playerId)
            let fromScorer = scorer.map { " from " + $0.fullName } ?? ""
            var lateEffects: [PressEffect] = [.squadLift]
            if let scorer { lateEffects.append(.playerLift(scorer.id)) }
            opener = PressQuestionItem(id: "open", text: "A winner in the \(last.minute)th minute\(fromScorer). Did you think it was slipping away?", answers: [
                ans(0, .praise, "Never. This team keeps going until the whistle. That's the mentality we've built.", "The late goal becomes the club's story of the season so far. Everyone is lifted.", lateEffects),
                ans(1, .demand, "Yes, and that worries me. We made it far harder than it needed to be.", "Your honesty lands with the board. The players feel it a little.", [.board(2), .squadSting]),
                ans(2, .deflect, "My heart rate says yes. But a win is a win, however it comes.", "The quote gets a laugh in the room and a lot of shares online.")
            ])
        } else if outcome == "W" {
            opener = PressQuestionItem(id: "open", text: "A \(gf)-\(ga) win over \(opp). Is this the standard from now on?", answers: [
                ans(0, .praise, "It has to be, and these players are capable of it. I'm proud of them.", "The dressing room lifts. The players who featured are in high spirits.", [.squadLift]),
                ans(1, .demand, "It's the minimum. We can play much better than that.", "Even after a win you want more. A few quieter performers feel the heat.", [.squadSting]),
                ans(2, .deflect, "Let's not get carried away. One game at a time.", "A measured answer. The headlines move on.")
            ])
        } else if outcome == "L" && margin >= 3 {
            opener = PressQuestionItem(id: "open", text: "Beaten \(gf)-\(ga) by \(opp). Is that the worst performance since you took charge?", answers: [
                ans(0, .praise, "I won't hang my players out to dry in public. We win together and we lose together.", "The players are grateful. The board wonder whether you are too soft.", [.squadLift, .board(-3)]),
                ans(1, .demand, "It was unacceptable. Some of them won't play next week, I promise you that.", "The board approve. The worst performers are stung, and the whole squad knows it.", [.squadSting, .board(4)]),
                ans(2, .deflect, "I'm not going to judge it tonight. I'll watch it back and deal with it privately.", "A careful answer. The press fill the gap with their own criticism.", [.board(-1)])
            ])
        } else if outcome == "L" {
            opener = PressQuestionItem(id: "open", text: "A \(gf)-\(ga) defeat to \(opp). Where did it go wrong?", answers: [
                ans(0, .praise, "Small margins. The effort was there and I can't fault the players for that.", "The squad appreciate the backing, but the board are not convinced.", [.squadLift, .board(-2)]),
                ans(1, .demand, "In both boxes. We didn't defend and we didn't finish. Not good enough.", "The board approve of your standards. The poorest performers are stung.", [.squadSting, .board(3)]),
                ans(2, .deflect, "Credit to \(opp). They took their chances and we didn't.", "A gracious answer. The story moves on quickly.")
            ])
        } else if gf >= 3 {
            opener = PressQuestionItem(id: "open", text: "\(gf)-\(ga). Great entertainment, but are you happy with a draw?", answers: [
                ans(0, .praise, "The attacking play was brilliant. If we defend like we attack, we'll be fine.", "The forwards love it. The defenders less so.", [.squadLift]),
                ans(1, .demand, "Scoring \(gf) and not winning? That's a defensive disaster.", "The back line know exactly who you mean.", [.squadSting, .board(2)]),
                ans(2, .deflect, "It was a great game to watch. Ask me tomorrow how I feel about it.", "A smile in the room. The headline writers love the scoreline anyway.")
            ])
        } else if noPoints {
            opener = PressQuestionItem(id: "open", text: "Level with \(opp), \(gf)-\(ga). Are you happy with where the tie stands?", answers: [
                ans(0, .praise, "Yes. \(opp) are a good side and we matched them all night.", "The players take belief into the next game.", [.squadLift]),
                ans(1, .demand, "No. We had the chances to settle it tonight and we didn't.", "Your frustration is clear. The forwards feel it.", [.squadSting, .board(1)]),
                ans(2, .deflect, "It's all still to play for. We'll be ready.", "A neutral answer. The headlines move on.")
            ])
        } else {
            opener = PressQuestionItem(id: "open", text: "A draw with \(opp). Two points dropped, or one gained?", answers: [
                ans(0, .praise, "One gained. \(opp) are a good side and we matched them all day.", "The players take the positives into the next game.", [.squadLift]),
                ans(1, .demand, "Two dropped. We should be winning games like that.", "Your frustration is clear. The board like the ambition.", [.squadSting, .board(2)]),
                ans(2, .deflect, "A point's a point. We'll see what it's worth in May.", "A neutral answer. The headlines move on.")
            ])
        }

        // MARK: Player of the match.
        if let potm = name(result.manOfTheMatch) {
            add(5, "potm", outcome == "L"
                ? "\(potm.fullName) was the best player on the pitch in a losing side. Did the others let him down?"
                : "\(potm.fullName) was outstanding. Is he the most important player in your squad right now?", [
                ans(0, .praise, "He's world class on days like this. I'd put him against anyone.", "\(potm.lastName) hears every word. His confidence is sky high.", [.playerLift(potm.id)]),
                ans(1, .demand, "He was good, but I expect that from him every week. That's his level.", "\(potm.lastName) takes it as a challenge. Some see it as harsh.", [.playerSting(potm.id), .board(1)]),
                ans(2, .deflect, "Football's a team game. I don't single players out.", "The squad like the answer. \(potm.lastName) would have liked a mention.")
            ])
        }

        // MARK: A hat-trick or a brace.
        let goalsByPlayer = Dictionary(grouping: ourGoals.compactMap { $0.playerId }, by: { $0 }).mapValues(\.count)
        if let top = goalsByPlayer.max(by: { $0.value < $1.value }), top.value >= 2,
           let scorer = name(top.key), top.key != result.manOfTheMatch {
            let count = top.value
            add(count >= 3 ? 9 : 6, "goals", count >= 3
                ? "A hat-trick for \(scorer.fullName). Does he keep the match ball, and where does he go from here?"
                : "Two goals for \(scorer.fullName). Is he finally finding his best form?", [
                ans(0, .praise, "He's a natural finisher. Give him chances and he scores. Simple as that.", "\(scorer.lastName) is grinning in the corridor. His morale is through the roof.", [.playerLift(scorer.id)]),
                ans(1, .demand, "He could have had more. I'll keep pushing him, because there's more in him.", "\(scorer.lastName) takes the challenge, but he hoped for more praise.", [.playerSting(scorer.id)]),
                ans(2, .deflect, "The service he got was excellent. Credit to the whole team.", "The creators in midfield appreciate the mention.", [.squadLift])
            ])
        }

        // MARK: A red card.
        if let red = events.first(where: { ($0.type == .redCard || $0.type == .secondYellow) && $0.clubId == uid }),
           let sentOff = name(red.playerId) {
            add(9, "red", "\(sentOff.fullName) was sent off in the \(red.minute)th minute. Did he let the team down?", [
                ans(0, .praise, "No. He's a committed player, and committed players sometimes mistime a tackle.", "\(sentOff.lastName) is grateful for your backing.", [.playerLift(sentOff.id), .board(-1)]),
                ans(1, .demand, "Yes. It was reckless, and it could have cost us. We'll deal with it internally.", "\(sentOff.lastName) is stung by the public criticism. The board approve of the discipline.", [.playerSting(sentOff.id), .board(2)]),
                ans(2, .deflect, "I need to see it again before I comment. The referee had a split second.", "A diplomatic answer. The football association will not be calling.")
            ])
        }
        if events.contains(where: { ($0.type == .redCard || $0.type == .secondYellow) && $0.clubId == opponentId }) {
            add(6, "oppRed", "\(opp) were down to ten men. Did that decide the game?", [
                ans(0, .praise, "It helped, but my players still had to break them down, and they did it well.", "The players appreciate you crediting them.", [.squadLift]),
                ans(1, .demand, "Against ten men we should have been far more ruthless.", "The forwards feel the heat.", [.squadSting]),
                ans(2, .deflect, "That's the referee's job. I only talk about my team.", "No headlines from that one.")
            ])
        }

        // MARK: Injury news.
        if let inj = events.first(where: { $0.type == .injury && $0.clubId == uid }), let hurt = name(inj.playerId) {
            add(8, "injury", "\(hurt.fullName) went off injured. What's the latest?", [
                ans(0, .praise, "He's a tough lad. He'll be back sooner than people think.", "\(hurt.lastName) appreciates the faith while he recovers.", [.playerLift(hurt.id)]),
                ans(1, .demand, "It doesn't look good. Others will have to step up now.", "The fringe players hear an opportunity. \(hurt.lastName) is down.", [.playerSting(hurt.id)]),
                ans(2, .deflect, "The medical team will assess him. I won't guess tonight.", "A sensible answer. The press wait for news.")
            ])
        }

        // MARK: A missed penalty.
        if let miss = events.first(where: { $0.type == .penaltyMissed && $0.clubId == uid }), let taker = name(miss.playerId) {
            add(7, "penMiss", "\(taker.fullName) missed a penalty. Will he take the next one?", [
                ans(0, .praise, "Absolutely. He's our taker and he has my full trust.", "\(taker.lastName) is relieved. His confidence recovers.", [.playerLift(taker.id)]),
                ans(1, .demand, "We'll see. Penalties are about nerve, and today he didn't have it.", "\(taker.lastName) feels the doubt. Other players fancy the job.", [.playerSting(taker.id)]),
                ans(2, .deflect, "Great players miss penalties. Let's not make it a story.", "The story fades by the morning.")
            ])
        }

        // MARK: A young player.
        let youth = club.players.filter { $0.age <= 20 && (result.playerRatings[$0.id] ?? 0) >= 7.0 }
            .max(by: { (result.playerRatings[$0.id] ?? 0) < (result.playerRatings[$1.id] ?? 0) })
        if let kid = youth {
            add(5, "youth", "\(kid.fullName) is only \(kid.age), and he looked at home tonight. How good can he be?", [
                ans(0, .praise, "As good as he wants to be. He has a real future at this club.", "\(kid.lastName) is walking on air. The academy staff are delighted.", [.playerLift(kid.id)]),
                ans(1, .demand, "He's done nothing yet. Let's not build him up after one good game.", "You protect him from the hype. He hoped for a little praise.", [.playerSting(kid.id), .board(1)]),
                ans(2, .deflect, "He'll keep learning. We'll manage his minutes carefully.", "A wise answer. The fans can't wait to see more of him.")
            ])
        }

        // MARK: Defence.
        if ga == 0 {
            add(3, "cleanSheet", "Another clean sheet. Is the defence the foundation of this team?", [
                ans(0, .praise, "The back line and the keeper were superb. Everything starts there.", "The defenders feel appreciated for once.", [.squadLift]),
                ans(1, .demand, "We defend as a team. The forwards have to start contributing more goals.", "The forwards hear the message.", [.squadSting]),
                ans(2, .deflect, "Clean sheets are nice. Wins are what count.", "The answer barely makes the papers.")
            ])
        } else if ga >= 3 {
            add(6, "leaky", "\(ga) goals conceded today. Do you need a new defender?", [
                ans(0, .praise, "I trust the players I have. They'll fix it on the training ground.", "The defenders are relieved to have your backing.", [.squadLift, .board(-1)]),
                ans(1, .demand, "Maybe. If the current group can't defend, I'll find people who can.", "The back four are rattled. The board note the transfer hint.", [.squadSting, .board(1)]),
                ans(2, .deflect, "I won't discuss transfers tonight.", "Speculation fills tomorrow's papers anyway.")
            ])
        }

        // MARK: The derby.
        if let derby {
            add(7, "derby", outcome == "W" ? "The \(derby) is yours. What does that mean to the supporters?"
                : outcome == "L" ? "Losing the \(derby) hurts. What do you say to the supporters?"
                : "Honours even in the \(derby). Is a draw enough for the supporters?", [
                ans(0, .praise, "This club's supporters are the best in the country. Tonight was for them.", "The fans love it. The quote is printed on scarves by the weekend.", [.squadLift]),
                ans(1, .demand, "The supporters deserve to win this game every time. We owe them that.", "The fans agree. The players feel the weight of it.", [.squadSting, .board(2)]),
                ans(2, .deflect, noPoints ? "It's a big game, but it's still just one game." : "It's a big game, but it's still three points like any other.", "The supporters wanted more passion than that.", [.board(-1)])
            ])
        }

        // MARK: Europe and cup runs.
        if fixture.isEuropean {
            add(6, "europe", "\(fixture.competition) nights like this. How far can this team go in Europe?", [
                ans(0, .praise, "All the way. I wouldn't swap my players for anyone in this competition.", "The squad loves the belief. Expectations rise.", [.squadLift, .board(-1)]),
                ans(1, .demand, "Only as far as our concentration lets us. We have to be sharper at this level.", "The players know European football punishes mistakes.", [.squadSting, .board(1)]),
                ans(2, .deflect, "We'll take it round by round. Nobody here is getting carried away.", "A sensible answer. The board approve.", [.board(1)])
            ])
        } else if isPlayOff {
            if isFirstLeg {
                add(5, "playoff", "Half of the play-off semi-final done. What do you need in the second leg?", [
                    ans(0, .praise, "Exactly what we showed tonight: courage. These players won't freeze.", "The squad are fired up for the return leg.", [.squadLift]),
                    ans(1, .demand, "A lot more composure. Play-offs are won by the team that makes fewer mistakes.", "The players know the margins.", [.squadSting, .board(1)]),
                    ans(2, .deflect, "One game at a time. We'll prepare the same way we always do.", "A steady answer. The supporters count down the days.")
                ])
            } else if isFinal {
                add(9, "playoff", outcome == "W" ? "Promoted through the play-off final. What does this mean to the club?"
                    : "Beaten in the play-off final. How do you pick the players up?", [
                    ans(0, .praise, outcome == "W" ? "Everything. The players, the staff and the fans deserve this day." : "They gave me everything all season. I couldn't be prouder of them.",
                        outcome == "W" ? "The celebrations go on long into the night." : "The players appreciate your loyalty in the worst moment.", [.squadLift]),
                    ans(1, .demand, outcome == "W" ? "Enjoy tonight. Tomorrow the work starts, because the next level is much harder." : "We fell short when it mattered. We have to come back stronger.",
                        "The board like the ambition.", [.board(2)]),
                    ans(2, .deflect, outcome == "W" ? "I'll let the players speak tonight. This is their moment." : "It's too raw to talk about now.", "The cameras turn to the players.")
                ])
            } else {
                add(6, "playoff", wonTie ? "Through to the play-off final. One game from promotion. How do you handle that?"
                    : "Out of the play-offs. Was this season still a success?", [
                    ans(0, .praise, wonTie ? "We embrace it. Days like this are why we do the job." : "Yes. Nobody expected us to get this far, and the players should be proud.",
                        wonTie ? "The squad are buzzing about the final." : "The players appreciate the perspective.", [.squadLift]),
                    ans(1, .demand, wonTie ? "We've won nothing yet. The final is the only game that counts." : "No. We wanted promotion and we didn't get it.",
                        "The players know what is at stake.", [.squadSting, .board(1)]),
                    ans(2, .deflect, wonTie ? "We'll prepare for the final like any other game." : "We'll review the season properly in the summer.", "A measured answer.")
                ])
            }
        } else if isDomesticKnockout {
            let comp = fixture.competition
            if isFirstLeg {
                add(5, "cup", "The \(comp) semi-final is half played. Is the final in your thoughts yet?", [
                    ans(0, .praise, "Of course. The players can taste it, and so can the supporters.", "Cup fever grips the dressing room.", [.squadLift]),
                    ans(1, .demand, "Not for a second. We haven't won anything yet.", "The players keep their focus on the second leg.", [.squadSting, .board(1)]),
                    ans(2, .deflect, "The second leg comes first. Then we'll talk.", "A careful answer.")
                ])
            } else if isFinal {
                add(9, "cup", outcome == "W" ? "You've won the \(comp). Where does this rank in your career?"
                    : "Beaten in the \(comp) final. How much does that hurt?", [
                    ans(0, .praise, outcome == "W" ? "At the very top. This trophy belongs to the players and the supporters." : "It hurts, but I'm proud of every one of them for getting us here.",
                        outcome == "W" ? "The dressing room is a party. The supporters will never forget it." : "The players appreciate your backing in defeat.", [.squadLift]),
                    ans(1, .demand, outcome == "W" ? "It's one trophy. A club like this should want more of them." : "Finals are there to be won. Getting here is not enough.",
                        outcome == "W" ? "The board love the hunger." : "The players feel the sting of it.", outcome == "W" ? [.board(3)] : [.squadSting, .board(1)]),
                    ans(2, .deflect, outcome == "W" ? "Ask me tomorrow. Tonight I just want to enjoy it with the players." : "Credit to \(opp). They were the better side on the day.", "The cameras turn back to the pitch.")
                ])
            } else {
                let round = tieRound.map { " \($0)" } ?? ""
                let won = wonTie
                add(5, "cup", won ? "Through the \(comp)\(round). Can you win it this year?"
                    : "Out of the \(comp) in the\(round). Will that free you up for the league?", [
                    ans(0, .praise, won ? "Why not? The players love this competition and so do I." : "The players gave everything. Now all our focus is on the league.",
                        won ? "Cup fever grips the dressing room." : "The players appreciate your understanding.", [.squadLift]),
                    ans(1, .demand, won ? "Only if we keep improving. Nobody's place is safe for the next round." : "Going out hurts, and it should. We wanted to go further.",
                        "The fringe players know their chance depends on their performance.", [.squadSting, .board(1)]),
                    ans(2, .deflect, won ? "We'll see who we get in the draw. One round at a time." : "The cup was a bonus. The league is the priority.",
                        won ? "A sensible answer. The supporters dream anyway." : "The supporters wanted a little more romance from you.")
                ])
            }
        }

        // MARK: The table and form.
        let table = currentLeagueStandings
        if isLeagueGame, let pos = table.firstIndex(where: { $0.clubId == uid }), table.count > 4, table[pos].played >= 5 {
            let position = pos + 1
            if position <= 2 {
                add(4, "title", "You're \(position == 1 ? "top of the league" : "second") after \(table[pos].played) games. Is this a title challenge?", [
                    ans(0, .praise, "These players can beat anyone. Why shouldn't we dream?", "The dressing room believes. So do the fans.", [.squadLift, .board(-1)]),
                    ans(1, .demand, "It's far too early. If we think we've made it, we'll fall away.", "The squad keep their feet on the ground.", [.board(2)]),
                    ans(2, .deflect, "Ask me in April. The table means nothing yet.", "The answer gives nothing away.")
                ])
            } else if position > table.count - 3 {
                add(6, "relegation", "You're \(position)th, in the relegation places. Are you worried?", [
                    ans(0, .praise, "Not with this group. They'll fight their way out of it.", "The players appreciate the faith. The board are less sure.", [.squadLift, .board(-2)]),
                    ans(1, .demand, "Of course. Everybody here needs to realise how serious this is.", "The squad feels the pressure. The board like your urgency.", [.squadSting, .board(3)]),
                    ans(2, .deflect, "There are a lot of games left. We focus on the next one.", "The press doubt you, but the message is calm.")
                ])
            }
            let form = table[pos].form.suffix(5)
            if form.count >= 4 && form.allSatisfy({ $0 == "W" }) {
                add(4, "streak", "That's \(form.count) wins in a row. What's the secret?", [
                    ans(0, .praise, "Hard work from the players. They deserve all the credit.", "The squad is flying.", [.squadLift]),
                    ans(1, .demand, "Streaks end. When this one does, I want to see how we react.", "The players stay alert.", [.board(1)]),
                    ans(2, .deflect, "No secret. We just prepare properly.", "A modest answer that the fans enjoy.")
                ])
            } else if form.filter({ $0 == "L" }).count >= 3 {
                let defeats = form.filter({ $0 == "L" }).count
                add(7, "slump", "\(defeats) defeats in your last \(form.count). Is your job under threat?", [
                    ans(0, .praise, "The players are behind me and I'm behind them. We'll turn this around together.", "The squad rally round you. The board stay quiet.", [.squadLift, .board(-1)]),
                    ans(1, .demand, "That's a question for the board. My job is to demand more from this squad, and I will.", "The board respect the fight. The players feel the pressure.", [.squadSting, .board(3)]),
                    ans(2, .deflect, "I don't think about that. I think about the next game.", "The question hangs in the air, but the answer is calm.")
                ])
            }
        }

        // MARK: The other manager.
        if outcome != "W" || Double.random(in: 0..<1, using: &rng) < 0.5 {
            let claim = outcome == "W" ? "said \(opp) deserved at least a draw" : "said \(opp) were the better team by a distance"
            add(3, "oppManager", "\(oppManager) \(claim). Your response?", [
                ans(0, .praise, "He's entitled to his view. I'm just proud of how my players fought.", "The squad like your loyalty.", [.squadLift]),
                ans(1, .demand, "He can say what he likes. My players need to make sure nobody can say that next time.", "A pointed answer. The players get the message.", [.squadSting, .board(1)]),
                ans(2, .deflect, "I have a lot of respect for \(oppManager). I won't get into a war of words.", "A classy answer. The papers move on.")
            ])
        }

        // MARK: Transfer talk.
        if isTransferWindowOpen, let star = club.players.max(by: { $0.overall < $1.overall }) {
            add(4, "rumour", "There are reports of interest in \(star.fullName). Is he for sale?", [
                ans(0, .praise, "Not a chance. He's the heart of this team and he's staying.", "\(star.lastName) is delighted by your backing. The board note you've closed the door.", [.playerLift(star.id), .board(-1)]),
                ans(1, .demand, "Every player has a price. If someone meets it, we'll talk.", "\(star.lastName) is unsettled. The board appreciate the business sense.", [.playerSting(star.id), .board(2)]),
                ans(2, .deflect, "I don't comment on speculation.", "The rumours carry on regardless.")
            ])
        }

        // MARK: The numbers.
        let ours = isHome ? result.homeStats : result.awayStats
        let theirs = isHome ? result.awayStats : result.homeStats
        if ours.possession >= 60 && outcome != "W" {
            add(6, "possession", "\(Int(ours.possession))% of the ball and no win. Is your style too slow?", [
                ans(0, .praise, "We controlled the game. On another day we win comfortably.", "The players believe in the approach.", [.squadLift]),
                ans(1, .demand, "Possession means nothing without goals. We need to be braver in the final third.", "The attackers feel the pressure.", [.squadSting, .board(1)]),
                ans(2, .deflect, "Football isn't decided by possession. We'll keep working.", "The stats people argue about it all week.")
            ])
        }
        if ours.possession <= 40 && outcome == "W" {
            add(5, "smash", "Only \(Int(ours.possession))% possession, but you won. Was that the plan?", [
                ans(0, .praise, "Exactly the plan. The players executed it perfectly.", "The squad feel tactically brilliant.", [.squadLift]),
                ans(1, .demand, "No. We gave the ball away far too cheaply. We rode our luck.", "An honest answer. The midfield take note.", [.squadSting, .board(1)]),
                ans(2, .deflect, "We'll take the points however they come.", "The pundits debate it on the radio.")
            ])
        }
        if theirs.shots >= 18 {
            add(5, "shotsAgainst", "\(opp) had \(theirs.shots) shots. Why did your team let them have so many?", [
                ans(0, .praise, "We defended with our lives. The effort was magnificent.", "The defenders feel their work was noticed.", [.squadLift]),
                ans(1, .demand, "That's far too many. We'll be working on it all week.", "Training is going to be tough, and the players know it.", [.squadSting, .board(1)]),
                ans(2, .deflect, "Many of them were from distance. We were comfortable.", "The answer raises a few eyebrows.")
            ])
        }
        if ours.saves >= 6, let keeper = club.players.first(where: { $0.primaryPosition == .GK && result.playerRatings[$0.id] != nil }) {
            add(6, "keeper", "\(keeper.fullName) made \(ours.saves) saves. Did he keep you in the game?", [
                ans(0, .praise, "He was unbelievable. One of the best goalkeeping displays I've seen.", "\(keeper.lastName) is delighted. Keepers rarely get the headlines.", [.playerLift(keeper.id)]),
                ans(1, .demand, "He did his job. The problem is he had to make that many saves.", "The defence know who you are really talking about.", [.squadSting]),
                ans(2, .deflect, "That's what he's paid for. He's a very good goalkeeper.", "A quiet nod to \(keeper.lastName).")
            ])
        }
        if ours.xG >= theirs.xG + 1.2 && outcome != "W" {
            add(6, "xg", "The chances were all yours today. Is finishing the problem?", [
                ans(0, .praise, "We created plenty. Keep doing that and the goals will come.", "The forwards appreciate the patience.", [.squadLift]),
                ans(1, .demand, "Yes. We have to be more clinical. It cost us today.", "The strikers are stung.", [.squadSting, .board(2)]),
                ans(2, .deflect, "Some days the ball doesn't go in. That's football.", "A shrug that the fans accept.")
            ])
        }
        let subGoal = ourGoals.first { g in
            events.contains { $0.type == .substitution && $0.clubId == uid && $0.playerId == g.playerId && $0.minute <= g.minute }
        }
        if let sg = subGoal, let sub = name(sg.playerId) {
            add(7, "supersub", "\(sub.fullName) came off the bench and scored. Has he earned a start?", [
                ans(0, .praise, "He's given me a real headache. He'll be in contention, for sure.", "\(sub.lastName) is thrilled. The starter in his place is nervous.", [.playerLift(sub.id)]),
                ans(1, .demand, "One goal doesn't earn a place. He has to do it every day in training.", "\(sub.lastName) wanted more credit than that.", [.playerSting(sub.id)]),
                ans(2, .deflect, "Everyone in the squad has a role. That was his today.", "The squad like the answer.")
            ])
        }
        if events.contains(where: { $0.type == .varDecision }) {
            add(5, "var", "VAR played a big part tonight. Are you happy with how it was used?", [
                ans(0, .praise, "I'll only talk about my players. They handled every decision brilliantly.", "The players appreciate the focus on them.", [.squadLift]),
                ans(1, .demand, "We can't rely on VAR. We have to make sure decisions don't matter.", "The players take responsibility.", [.squadSting]),
                ans(2, .deflect, "No comment. I don't want a fine.", "The room laughs. The governing body is not called.")
            ])
        }
        if let next = season.nextFixture(forClub: uid), next.id != fixture.id {
            let nextOpp = clubName(for: next.homeClubId == uid ? next.awayClubId : next.homeClubId)
            add(3, "next", "Next up is \(nextOpp) in the \(next.competition). What are you expecting?", [
                ans(0, .praise, "With this group, I'm confident going into any game.", "The squad carry the confidence into training.", [.squadLift]),
                ans(1, .demand, "A much better performance than today. Nobody is guaranteed a place.", "The squad know places are up for grabs.", [.squadSting]),
                ans(2, .deflect, "A tough game. We'll prepare properly as always.", "Standard stuff. The press move on.")
            ])
        }
        if let captain = club.players.first(where: { $0.id == club.tactics.captain }), result.playerRatings[captain.id] != nil {
            add(3, "captain", "How important was \(captain.fullName)'s leadership tonight?", [
                ans(0, .praise, "Massive. He's an extension of me on the pitch.", "\(captain.lastName) stands a little taller.", [.playerLift(captain.id)]),
                ans(1, .demand, "As captain, I expect him to lead even better than that.", "\(captain.lastName) takes the message seriously.", [.playerSting(captain.id)]),
                ans(2, .deflect, "We have leaders all over the pitch.", "The squad nod in agreement.")
            ])
        }

        // MARK: The crowd.
        if isHome {
            add(2, "crowd", "The atmosphere at \(club.stadium) was something else tonight. How much did the crowd help?", [
                ans(0, .praise, "They were our twelfth man. The players felt every bit of it.", "The supporters love the tribute. Season ticket enquiries rise.", [.squadLift]),
                ans(1, .demand, "They were brilliant. We have to give them more to shout about.", "The players feel they owe the fans.", [.squadSting]),
                ans(2, .deflect, "Our supporters are always loud. We're lucky to have them.", "A warm answer. Everyone moves on.")
            ])
        } else {
            add(2, "travel", "The away end was full of your supporters. What would you say to them?", [
                ans(0, .praise, "Thank you. You don't travel all that way for nothing, and the players know it.", "The travelling fans love it. The players are lifted.", [.squadLift]),
                ans(1, .demand, "They deserve better than some of what we showed them today.", "The players feel they let the travelling fans down.", [.squadSting]),
                ans(2, .deflect, "We appreciate them every week, home and away.", "The fans nod along.")
            ])
        }

        // Highest priority first, with a stable shuffle among equals; up to
        // four follow the opener.
        let ordered = questions.map { ($0.priority, UInt64.random(in: 0...UInt64.max, using: &rng), $0.item) }
            .sorted { $0.0 != $1.0 ? $0.0 > $1.0 : $0.1 < $1.1 }
            .map(\.2)
        let conference = [opener] + ordered.prefix(5)
        // A women's club's press conference is about women.
        guard club.isWomen else { return conference }
        return conference.map { q in
            PressQuestionItem(id: q.id, text: Pronouns.feminine(q.text), answers: q.answers.map { a in
                PressAnswer(id: a.id, tone: a.tone, says: Pronouns.feminine(a.says), reaction: Pronouns.feminine(a.reaction), effects: a.effects)
            })
        }
    }

    /// The reporter asking question `number` (from 1) at this conference.
    public func pressReporterName(for fixture: Fixture, number: Int) -> (name: String, outlet: String) {
        pressReporter(for: fixture, question: number)
    }

    /// Applies one answer. The first answer marks the conference as held, so
    /// the press do not come back for this match.
    @discardableResult
    public func applyPressAnswer(_ answer: PressAnswer, fixtureId: UUID) -> String {
        if !answeredPressFixtureIds.contains(fixtureId) {
            answeredPressFixtureIds.append(fixtureId)
            if answeredPressFixtureIds.count > 12 { answeredPressFixtureIds.removeFirst(answeredPressFixtureIds.count - 12) }
        }
        guard let idx = clubs.firstIndex(where: { $0.isUserClub }),
              let fixture = season.fixtures.first(where: { $0.id == fixtureId }),
              let result = fixture.result else { return answer.reaction }
        let starters = Set(result.playerRatings.keys)
        for effect in answer.effects {
            switch effect {
            case .squadLift:
                for p in clubs[idx].players.indices where starters.contains(clubs[idx].players[p].id) {
                    clubs[idx].players[p].boostMorale()
                }
            case .squadSting:
                for p in clubs[idx].players.indices where starters.contains(clubs[idx].players[p].id)
                    && clubs[idx].players[p].id != result.manOfTheMatch
                    && (result.playerRatings[clubs[idx].players[p].id] ?? 7) < 6.5 {
                    clubs[idx].players[p].dampenMorale()
                }
            case .playerLift(let id):
                if let p = clubs[idx].players.firstIndex(where: { $0.id == id }) { clubs[idx].players[p].boostMorale() }
            case .playerSting(let id):
                if let p = clubs[idx].players.firstIndex(where: { $0.id == id }) { clubs[idx].players[p].dampenMorale() }
            case .board(let delta):
                jobSecurity.boardConfidence = min(100, max(0, jobSecurity.boardConfidence + delta))
            }
        }
        return answer.reaction
    }
}
