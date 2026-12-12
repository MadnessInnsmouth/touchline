//
//  SimulateAhead.swift
//  Touchline
//
//  Simulating ahead from the Calendar: to the next match, a number of
//  matches, a date, the end of the season or several seasons. The user's
//  own matches get an instant result, everything else plays as normal, and
//  it stops for anything that needs the manager (a bid, the board, an
//  injury, deadline day, the sack) unless told not to.
//

import Foundation

extension GameState {

    /// How far to go.
    public enum SimTarget: Equatable {
        case matches(Int)
        case date(String)        // "yyyy-MM-dd"
        case endOfSeason
        case seasons(Int)
    }

    /// What stopped (or ended) a simulation.
    public enum SimStop: Equatable {
        case reached
        case needsAttention(String)
        case sacked
        case seasonOver
    }

    /// Mail worth stopping for: decisions, the board, contracts, injuries
    /// and the club's own transfer business.
    func isImportantMail(_ item: NewsItem) -> Bool {
        guard item.isInboxMessage else { return false }
        if let offerId = item.transferOfferId,
           pendingTransferOffers.contains(where: { $0.id == offerId && $0.isLive }) { return true }
        switch item.category {
        case .board, .contractExpiry, .injury: return true
        default: return false
        }
    }

    /// One step of a simulation: the user's next match (instant result and
    /// the rest of its round), or a day of the calendar. Returns a line for
    /// the ticker when a match was played.
    func simulateAheadStep() -> String? {
        if isEndOfSeason { return nil }
        // A user match dated today, or one left behind on an earlier date
        // (that used to stall the sim on "match day" forever).
        healOverdueUserFixture()
        if let fixture = todaysUserFixture, selectTodaysUserFixture() {
            applyTeamTalkIfNeeded()
            guard simulateFixture(id: fixture.id) else { return nil }
            finishMatchweekAfterUserMatch()
            closeFinishedMatch()
            guard let played = season.fixtures.first(where: { $0.id == fixture.id }),
                  let r = played.result, let uid = userClubId else { return nil }
            let letter = r.outcomeLetter(for: uid)
            let word = letter == "W" ? "Won" : letter == "L" ? "Lost" : "Drew"
            let opponent = clubName(for: played.homeClubId == uid ? played.awayClubId : played.homeClubId)
            return "\(played.date): \(word) \(r.scoreLine) \(played.homeClubId == uid ? "v" : "at") \(opponent) (\(played.competition))"
        }
        switch advanceCalendarOneDay() {
        case .matchDay, .advanced, .seasonOver: return nil
        }
    }

    /// Deadline day on autopilot: every hour played at once.
    func playWholeDeadlineDay() {
        guard deadlineDayDue else { return }
        for hour in Self.deadlineDayFirstHour...Self.deadlineDayLastHour { playDeadlineDayHour(hour) }
    }
}
