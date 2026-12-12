//
//  DeadlineDay.swift
//  Touchline
//
//  Transfer deadline day: the last day of each window (31 August and
//  31 January). The calendar stops on it, and the manager can play it hour
//  by hour, from 9am to the 11pm deadline: clubs scramble for late deals
//  (paying over the odds), and bids can arrive for his players right up to
//  the last minute.
//

import Foundation

extension GameState {

    /// The deadline in the current window, "yyyy-MM-dd", or nil when shut.
    public var transferDeadlineDate: String? {
        let year = String(season.currentDate.prefix(4))
        switch currentMonth {
        case 6, 7, 8: return "\(year)-08-31"
        case 1: return "\(year)-01-31"
        default: return nil
        }
    }

    /// Today is deadline day.
    public var isDeadlineDay: Bool {
        transferDeadlineDate == season.currentDate
    }

    /// Deadline day has been played (the window-closed story is out today).
    public var deadlineDayFinished: Bool {
        news.contains { $0.headline == "The Transfer Window Has Closed" && $0.date == season.currentDate }
    }

    /// A manager's deadline day waiting to be played.
    public var deadlineDayDue: Bool {
        gameMode == .manageClub && isDeadlineDay && !deadlineDayFinished
    }

    /// Advances day by day, stopping on match day or on a deadline day still
    /// to be played. Returns true when match day has arrived.
    @discardableResult
    public func advanceToMatchOrDeadline() -> Bool {
        if deadlineDayDue { return false }
        for _ in 0..<400 {
            switch advanceCalendarOneDay() {
            case .matchDay: return true
            case .seasonOver: return false
            case .advanced: if deadlineDayDue { return false }
            }
        }
        return false
    }

    /// The first hour and the deadline (11pm) of deadline day.
    public static let deadlineDayFirstHour = 9
    public static let deadlineDayLastHour = 23

    /// One hour of deadline day: a few late deals between other clubs, and
    /// perhaps a bid for one of the manager's players. Returns what happened,
    /// for the ticker.
    @discardableResult
    public func playDeadlineDayHour(_ hour: Int) -> [String] {
        var ticker: [String] = []
        let clock = String(format: "%02d:00", hour)
        // The rush builds towards the deadline.
        let deals = hour >= 20 ? Int.random(in: 2...4) : hour >= 15 ? Int.random(in: 1...3) : Int.random(in: 0...2)
        for _ in 0..<deals {
            if let line = deadlineDayDeal() { ticker.append("\(clock) \(line)") }
        }
        // Bids for the manager's players, more likely as time runs out.
        let offersBefore = pendingTransferOffers.filter { $0.isIncoming && $0.isLive }.count
        if Double.random(in: 0..<1) < (hour >= 20 ? 0.5 : 0.25) {
            processAIIncomingBids()
        }
        let offersAfter = pendingTransferOffers.filter { $0.isIncoming && $0.isLive }.count
        if offersAfter > offersBefore {
            ticker.append("\(clock) A late bid has come in for one of your players. Check your inbox!")
        }
        // Your own bids get an answer within the hour.
        let mine = pendingTransferOffers.filter { $0.isLive && !$0.isIncoming && $0.status == .pending }.count
        if mine > 0 {
            answerUserBidsNow()
            ticker.append("\(clock) The selling club has answered your bid. Check your inbox!")
        }
        if gameMode == .createClub {
            ticker += ownerDeadlineHour(hour)
        }
        if hour == Self.deadlineDayLastHour {
            ticker.append("23:00 The window has slammed shut. No more deals until it reopens.")
            addNews(headline: "The Transfer Window Has Closed",
                    body: "Deadline day is over. Squads are set until the window reopens.",
                    category: .transfer, sender: NewsItem.newsDesk)
        }
        return ticker
    }

    /// A late deal between two other clubs: a bigger club pays over the odds
    /// for a smaller club's best player. Nil when nothing gets done.
    private func deadlineDayDeal() -> String? {
        let candidates = clubs.indices.filter { !clubs[$0].isUserClub && clubs[$0].finances.transferBudget > 500_000 }
        guard let buyerIdx = candidates.randomElement() else { return nil }
        let buyer = clubs[buyerIdx]
        let country = buyer.leagueTier.country
        // Sellers: smaller clubs in the same country.
        let sellers = clubs.indices.filter {
            $0 != buyerIdx && !clubs[$0].isUserClub && clubs[$0].leagueTier.country == country
                && clubs[$0].reputation < buyer.reputation && clubs[$0].players.count > 18
        }
        guard let sellerIdx = sellers.randomElement() else { return nil }
        let level = buyer.startingXIAverageOverall
        guard let target = clubs[sellerIdx].players
            .filter({ !$0.isOnLoan && Double($0.overall) >= level - 3 && $0.injury == nil })
            .max(by: { $0.overall < $1.overall }) else { return nil }
        // Deadline-day premium.
        let fee = Int(Double(max(target.value, 100_000)) * Double.random(in: 1.1...1.5))
        guard fee <= buyer.finances.transferBudget else { return nil }
        let wage = max(target.wage, Int(Double(target.wage) * 1.2))
        let sellerName = clubs[sellerIdx].name
        guard completeSigning(player: target, buyerIdx: buyerIdx, sellerIdx: sellerIdx,
                              fee: fee, wage: wage, years: Int.random(in: 2...5)) else { return nil }
        return "DONE DEAL: \(target.fullName) joins \(buyer.name) from \(sellerName) for \(Player.formatCurrency(fee))."
    }
}
