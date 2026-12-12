//
//  PressRoom.swift
//  Touchline
//
//  The big-match press conference: after derbies, cup ties, European nights
//  and play-offs, the manager faces two reporters (the result, then a
//  follow-up on the player of the match or the rivalry), and the answers
//  make tomorrow's back page.
//

import Foundation

extension GameState {

    /// Derbies, cup ties, European matches and play-offs get a full press
    /// conference after Player of the Match.
    public func isBigMatch(_ fixture: Fixture) -> Bool {
        if fixture.isCupTie || fixture.isEuropean { return true }
        return rivalry(between: fixture.homeClubId, and: fixture.awayClubId) != nil
    }

    /// The reporter asking a question: name and outlet, the same for the
    /// same match.
    public func pressReporter(for fixture: Fixture, question: Int) -> (name: String, outlet: String) {
        let names = ["Sam Holloway", "Priya Desai", "Tom Whitaker", "Lena Fischer", "Marco Bellini",
                     "Grace O'Neill", "Dan Okafor", "Sophie Lambert", "Josh Carter", "Elena Ruiz"]
        let outlets = ["The Daily Post", "Sport Tonight", "The Football Gazette", "Matchday Radio",
                       "The Evening Standard", "Back Page Weekly", "Terrace Talk", "The Chronicle"]
        let seed = (fixture.id.uuidString.hashValueStable & 0x7FFF_FFFF) + question * 7
        return (names[seed % names.count], outlets[(seed / 3) % outlets.count])
    }

    /// The second question: the player of the match, or the rivalry.
    public func pressFollowUp(for fixture: Fixture) -> String? {
        guard let uid = userClubId, let result = fixture.result,
              let opponentId = fixture.opponentId(for: uid) else { return nil }
        let outcome = result.outcomeLetter(for: uid)
        if let potmId = result.manOfTheMatch,
           let club = userClub, club.players.contains(where: { $0.id == potmId }),
           let potm = player(withId: potmId)?.player {
            return outcome == "L"
                ? "\(potm.fullName) was the best player on the pitch in a losing side. Did the others let him down?"
                : "\(potm.fullName) was outstanding. Is he the most important player in your squad right now?"
        }
        let opponent = clubName(for: opponentId)
        if let derby = rivalry(between: uid, and: opponentId)?.name {
            return "What does the \(derby) mean to you personally, after today?"
        }
        if fixture.isEuropean {
            return "How far can this team go in Europe?"
        }
        return "Their manager said \(opponent) deserved more today. Your response?"
    }

    /// Answers the follow-up. Praising the player of the match lifts him;
    /// demanding more stings the rest; a calm answer changes nothing.
    public func answerPressFollowUp(fixtureId: UUID, tone: PressTone) -> String {
        guard let fixture = season.fixtures.first(where: { $0.id == fixtureId }),
              let result = fixture.result,
              let idx = clubs.firstIndex(where: { $0.isUserClub }) else { return "" }
        let potmId = result.manOfTheMatch
        switch tone {
        case .praise:
            if let potmId, let p = clubs[idx].players.firstIndex(where: { $0.id == potmId }) {
                clubs[idx].players[p].boostMorale()
                return "\(clubs[idx].players[p].lastName) hears every word. His confidence is sky high."
            }
            return "The supporters love it. The quotes are all over social media within minutes."
        case .demand:
            let starters = Set(result.playerRatings.keys)
            for p in clubs[idx].players.indices where starters.contains(clubs[idx].players[p].id)
                && clubs[idx].players[p].id != potmId && (result.playerRatings[clubs[idx].players[p].id] ?? 7) < 6.3 {
                clubs[idx].players[p].dampenMorale()
            }
            return "A pointed answer. The players who struggled today know exactly who you meant."
        case .deflect:
            return "You give them nothing. The reporters move on to the next question."
        }
    }

    /// Tomorrow's back-page headline, from the result and the manager's tone.
    public func backPageHeadline(for fixture: Fixture, tone: PressTone) -> String {
        guard let uid = userClubId, let result = fixture.result,
              let opponentId = fixture.opponentId(for: uid) else { return "" }
        let club = clubName(for: uid).uppercased()
        let opponent = clubName(for: opponentId).uppercased()
        let boss = self.manager.fullName.split(separator: " ").last.map(String.init)?.uppercased() ?? "BOSS"
        switch (result.outcomeLetter(for: uid), tone) {
        case ("W", .praise): return "\(boss) SALUTES HIS HEROES AS \(club) SEE OFF \(opponent)"
        case ("W", .demand): return "NEVER SATISFIED: \(boss) WANTS MORE AFTER \(opponent) WIN"
        case ("W", _): return "\(club) DO THE JOB: \(boss) KEEPS FEET ON THE GROUND"
        case ("L", .praise): return "\(boss) STANDS BY BEATEN \(club)"
        case ("L", .demand): return "\(boss) TEARS INTO HIS PLAYERS AFTER \(opponent) DEFEAT"
        case ("L", _): return "\(boss) STAYS CALM AS \(club) FALL TO \(opponent)"
        case (_, .praise): return "\(boss): PROUD OF \(club) AFTER \(opponent) STALEMATE"
        case (_, .demand): return "\(boss) FUMES AT DROPPED POINTS AGAINST \(opponent)"
        default: return "HONOURS EVEN: \(club) AND \(opponent) SHARE THE SPOILS"
        }
    }

    /// Puts the back page in the news.
    public func publishBackPage(for fixture: Fixture, tone: PressTone, quote: String? = nil) {
        let headline = backPageHeadline(for: fixture, tone: tone)
        guard !headline.isEmpty else { return }
        let quoted = quote.map { " \"\($0)\"" } ?? ""
        addNews(headline: headline,
                body: "Tomorrow's back pages lead on the manager's words after \(fixture.competition).\(quoted)",
                category: .general, sender: NewsItem.newsDesk)
    }
}
