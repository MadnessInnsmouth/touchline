//
//  OwnerDepth.swift
//  Touchline
//
//  The chairman's deeper boardroom: board meetings that share out the
//  season's budget and set the manager's target, kit supplier tenders and
//  sponsor haggling, ultimatums and votes of confidence, supporters who
//  protest or celebrate, a monthly statement of accounts, the chairman's
//  press conference, deadline day sign-offs and multi-season stadium builds.
//
//  Everything here is stored on OwnerProfile, so older saves load with
//  sensible defaults.
//

import Foundation

// MARK: - Types

/// How a board meeting shares out the football budget, in percent.
public struct BoardSplit: Codable, Hashable {
    public var transfer: Int
    public var wages: Int
    public var facilities: Int
    public var youth: Int

    public init(transfer: Int = 30, wages: Int = 60, facilities: Int = 5, youth: Int = 5) {
        self.transfer = transfer
        self.wages = wages
        self.facilities = facilities
        self.youth = youth
    }

    public var total: Int { transfer + wages + facilities + youth }

    /// The same split scaled so it adds up to exactly 100.
    public var normalized: BoardSplit {
        let sum = max(1, total)
        var split = BoardSplit(transfer: transfer * 100 / sum, wages: wages * 100 / sum,
                               facilities: facilities * 100 / sum, youth: youth * 100 / sum)
        split.wages += 100 - split.total
        return split
    }
}

/// The club's kit supplier: a fixed fee plus a royalty on shirt sales.
public struct KitDeal: Codable, Hashable {
    public var supplier: String
    public var annualFee: Int
    /// Extra share of merchandise income paid to the club, in percent.
    public var royaltyPercent: Int
    public var yearsRemaining: Int
}

/// A kit supplier's bid for the contract.
public struct KitOffer: Codable, Hashable, Identifiable {
    public var id: UUID
    public var supplier: String
    public var annualFee: Int
    public var royaltyPercent: Int
    public var years: Int
    public var rounds: Int

    public init(id: UUID = UUID(), supplier: String, annualFee: Int, royaltyPercent: Int, years: Int, rounds: Int = 0) {
        self.id = id
        self.supplier = supplier
        self.annualFee = annualFee
        self.royaltyPercent = royaltyPercent
        self.years = years
        self.rounds = rounds
    }
}

/// "Win so many of the next league games, or else."
public struct ManagerUltimatum: Codable, Hashable {
    public var matches: Int
    public var winsNeeded: Int
    /// League games already played when it was issued.
    public var startPlayed: Int
    public var issuedDate: String
}

public enum OwnerDilemmaKind: String, Codable, Hashable {
    case protest
    case celebration
    case ultimatumFailed
}

/// A choice forced on the owner by events.
public struct OwnerDilemma: Codable, Hashable {
    public var kind: OwnerDilemmaKind
    public var headline: String
    public var detail: String
    public var createdDate: String
}

/// One answer to a dilemma, as shown on its card.
public struct OwnerDilemmaOption: Identifiable, Hashable {
    public let id: String
    public let title: String
    public let detail: String
}

/// The club's value at the end of a month.
public struct ValuationPoint: Codable, Hashable {
    public var month: String
    public var value: Int
}

/// One line of a monthly statement.
public struct ReportLine: Codable, Hashable {
    public var name: String
    public var amount: Int
}

/// A month's accounts, as the finance director presents them.
public struct OwnerMonthlyReport: Codable, Hashable, Identifiable {
    public var id: UUID
    /// "yyyy-MM".
    public var month: String
    /// "September 2026".
    public var title: String
    public var income: [ReportLine]
    public var spending: [ReportLine]
    public var closingBalance: Int
    public var debt: Int
    public var valuation: Int
    public var supporterMood: Int

    public var totalIncome: Int { income.reduce(0) { $0 + $1.amount } }
    public var totalSpending: Int { spending.reduce(0) { $0 + $1.amount } }
    public var net: Int { totalIncome - totalSpending }
}

/// How the chairman answers the press.
public enum OwnerPressTone: String, CaseIterable, Identifiable {
    case backManager = "Back the manager"
    case demandMore = "Demand better"
    case praiseFans = "Thank the supporters"
    case noComment = "No comment"

    public var id: String { rawValue }
}

// MARK: - GameState

extension GameState {

    /// The owner's club in the clubs array.
    var ownerClubIndex: Int? {
        guard gameMode == .createClub else { return nil }
        return clubs.firstIndex(where: { $0.isUserClub })
    }

    /// The slot just processed was a Wednesday. Weekly money (and weekly
    /// countdowns) only move on Saturdays, as the club's own income does.
    var ownerSlotWasMidweek: Bool {
        SeasonCalendar.isMidweek(season.currentWeek - 1)
    }

    /// The owner's club's league results this season, oldest first ("W", "D", "L").
    public var ownerLeagueResults: [String] {
        guard let uid = userClubId, let league = currentLeague else { return [] }
        return season.completedFixtures(forClub: uid)
            .filter { $0.competition == league.name && !$0.isCupTie && !$0.isEuropean }
            .compactMap { $0.result?.outcomeLetter(for: uid) }
    }

    /// Days from a "yyyy-MM-dd" date to today (a large number when unset).
    func ownerDaysSince(_ date: String) -> Int {
        guard !date.isEmpty else { return 9_999 }
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        guard let then = f.date(from: date), let now = f.date(from: season.currentDate) else { return 9_999 }
        return Calendar.current.dateComponents([.day], from: then, to: now).day ?? 9_999
    }

    /// Months of the season still to come, this one included.
    var ownerMonthsLeftInSeason: Int {
        let m = currentMonth
        if m >= 7 { return 12 - m + 6 }
        if m <= 5 { return 6 - m }
        return 1
    }

    /// Whether the owner's club has a permanent manager.
    var ownerHasManager: Bool {
        guard let club = userClub else { return false }
        return club.manager != "Interim Manager"
    }

    /// 1 = the strongest squad in the division.
    public var ownerSquadRank: (rank: Int, of: Int) {
        guard let club = userClub else { return (1, 1) }
        let peers = clubs.filter { $0.leagueTier == club.leagueTier }
        let better = peers.filter { $0.squadAverageOverall > club.squadAverageOverall }.count
        return (better + 1, max(1, peers.count))
    }

    // MARK: Weekly and season hooks

    /// Weekly owner upkeep, after the club's own business week.
    func runOwnerDepthWeek() {
        guard let idx = ownerClubIndex else { return }
        if !ownerHasManager { owner.ultimatum = nil }

        if !ownerSlotWasMidweek {
            if owner.boycottWeeks > 0 { owner.boycottWeeks -= 1 }
            if owner.celebrationWeeks > 0 {
                owner.celebrationWeeks -= 1
                let bonus = clubs[idx].finances.weeklyMerchandiseShare / 2
                clubs[idx].finances.balance += bonus
                seasonLedger?.merchandise += bonus
            }
            if let kit = owner.kitDeal, kit.royaltyPercent > 0 {
                let royalty = clubs[idx].finances.weeklyMerchandiseShare * kit.royaltyPercent / 100
                clubs[idx].finances.balance += royalty
                seasonLedger?.merchandise += royalty
            }
        }

        recordOwnerMonthIfNeeded(idx: idx)
        reviewOwnerFanEvents()

        // The January board meeting and the occasional winter takeover approach.
        if currentMonth == 1 {
            let key = ownerBoardMeetingKey
            if !owner.boardMeetingDue && owner.lastBoardMeetingKey != key {
                owner.boardMeetingDue = true
                addNews(headline: "Mid-Season Board Meeting",
                        body: "The window is open and the board want to review the budget and the manager's target. Hold the meeting from the Home screen.",
                        category: .board, sender: "Board Secretary")
            }
            considerMidSeasonTakeover()
        }
    }

    /// Season start: the summer board meeting, the kit contract and a fresh
    /// slate of votes and ultimatums.
    func ownerSeasonStartDepth() {
        guard let idx = ownerClubIndex else { return }
        owner.boardMeetingDue = true
        owner.votesOfConfidence = 0
        owner.ultimatum = nil
        owner.facilitiesFund = 0
        owner.youthFund = 0
        owner.youthFundMonthly = 0
        if var kit = owner.kitDeal {
            kit.yearsRemaining -= 1
            if kit.yearsRemaining <= 0 {
                clubs[idx].finances.sponsorshipIncome = max(0, clubs[idx].finances.sponsorshipIncome - kit.annualFee)
                owner.kitDeal = nil
                addNews(headline: "Kit Deal Ends",
                        body: "The \(kit.supplier) kit contract has run its course. Suppliers are bidding to replace it under Sponsors.",
                        category: .board, sender: "Commercial Director")
            } else {
                owner.kitDeal = kit
            }
        }
        if owner.kitDeal == nil { openKitTender() }
        addNews(headline: "Summer Board Meeting",
                body: "The board want to agree the season's budget, how it is split between transfers, wages, facilities and the academy, and what you expect of the manager. Hold the meeting from the Home screen.",
                category: .board, sender: "Board Secretary")
    }

    /// Season end, once the table is final: sponsors' performance bonuses
    /// and the supporters' verdict on a season of silverware.
    func ownerSeasonEndDepth(position: Int, teams: Int, promoted: Bool, honours: [String]) {
        guard let idx = ownerClubIndex else { return }
        let limit = owner.seasonObjective.lowestAcceptablePosition(teams: teams)
        if position <= limit || promoted {
            let bonus = owner.sponsorshipDeals.reduce(0) { $0 + $1.performanceBonus }
            if bonus > 0 {
                clubs[idx].finances.balance += bonus
                seasonLedger?.commercial += bonus
                addNews(headline: "Sponsors Pay Performance Bonuses",
                        body: "Meeting the season's target triggered \(Player.formatCurrency(bonus)) in bonuses from the club's partners.",
                        category: .finance, sender: "Commercial Director")
            }
        }
        owner.ultimatum = nil
        let trophies = honours.filter { $0 != "Relegated" }
        if !trophies.isEmpty && owner.dilemma == nil {
            owner.dilemma = OwnerDilemma(
                kind: .celebration,
                headline: "The City Wants a Party",
                detail: "\(trophies.joined(separator: ", ")). The supporters want to celebrate with the team. How does the club mark it?",
                createdDate: season.currentDate)
            owner.lastFanEventDate = season.currentDate
        }
    }

    /// After each of the owner's matches.
    func ownerAfterMatch(result: MatchResult, userWasHome: Bool) {
        guard gameMode == .createClub, let uid = userClubId else { return }
        checkUltimatum()
        let won = result.winnerClubId == uid
        let opponent = userWasHome ? result.awayClubId : result.homeClubId
        let streak = ownerLeagueResults.suffix(4)
        let derbyWin = won && rivalry(between: uid, and: opponent) != nil
        let fourWins = streak.count == 4 && streak.allSatisfy { $0 == "W" }
        guard owner.dilemma == nil, derbyWin || fourWins, ownerDaysSince(owner.lastFanEventDate) >= 28 else { return }
        owner.lastFanEventDate = season.currentDate
        owner.dilemma = OwnerDilemma(
            kind: .celebration,
            headline: derbyWin ? "Derby Delight" : "Four in a Row",
            detail: derbyWin ? "The derby is won and the town is ours. Supporters are singing in the streets. Do you join the party?"
                : "Four league wins on the bounce. The fans are dreaming. How does the club make the most of it?",
            createdDate: season.currentDate)
        adjustFans(2, reason: "Supporters celebrating")
    }

    // MARK: Board meeting

    /// "2026-27 summer" or "2026-27 january".
    public var ownerBoardMeetingKey: String {
        "\(season.year) \(currentMonth <= 5 ? "january" : "summer")"
    }

    /// The money a board meeting shares out: the transfer budget, a year's
    /// wage budget and whatever sits in the facilities and youth funds.
    public var boardMeetingPot: Int {
        guard let club = userClub else { return 0 }
        return max(0, club.finances.transferBudget) + max(0, club.finances.wageBudget) * 52
            + owner.facilitiesFund + owner.youthFund
    }

    /// The split the club is running on now, worked out from the budgets.
    public var currentBoardSplit: BoardSplit {
        guard let club = userClub else { return BoardSplit() }
        let pot = max(1, boardMeetingPot)
        let transfer = Int((Double(max(0, club.finances.transferBudget)) / Double(pot) * 100).rounded())
        let facilities = Int((Double(owner.facilitiesFund) / Double(pot) * 100).rounded())
        let youth = Int((Double(owner.youthFund) / Double(pot) * 100).rounded())
        return BoardSplit(transfer: transfer, wages: max(0, 100 - transfer - facilities - youth),
                          facilities: facilities, youth: youth)
    }

    /// What a split would give each area.
    public func boardMeetingAmounts(_ split: BoardSplit) -> (transfer: Int, weeklyWages: Int, facilities: Int, youth: Int) {
        let s = split.normalized
        let pot = boardMeetingPot
        return (pot * s.transfer / 100, pot * s.wages / 100 / 52, pot * s.facilities / 100, pot * s.youth / 100)
    }

    /// The manager's reading of a proposed budget and target, before it is
    /// agreed: a mood change and what he would say.
    public func managerViewOfMeeting(split: BoardSplit, objective: SeasonObjective) -> (mood: Int, lines: [String]) {
        guard let club = userClub else { return (0, []) }
        guard ownerHasManager else {
            return (0, ["The interim manager will work with whatever he is given."])
        }
        let personality = owner.managerContract?.personality ?? .levelHeaded
        let amounts = boardMeetingAmounts(split)
        var mood = 0
        var lines: [String] = []

        // The transfer budget against what he has now.
        let before = max(1, club.finances.transferBudget)
        let ratio = Double(amounts.transfer) / Double(before)
        let hungry = personality == .ambitious || personality == .demanding
        if ratio >= 1.25 {
            mood += hungry ? 8 : 5
            lines.append("A bigger transfer budget. He can go after the players he wants.")
        } else if ratio >= 0.95 {
            mood += 1
            lines.append("The transfer budget holds steady.")
        } else if ratio >= 0.7 {
            mood -= hungry ? 5 : 3
            lines.append("He is losing some of his transfer money and will tell you so.")
        } else {
            mood -= hungry ? 11 : 7
            lines.append("The transfer budget is slashed. He feels he is being asked to work with one hand tied.")
        }

        // Wages against the current bill.
        let bill = club.totalWeeklyWageBill
        if amounts.weeklyWages < bill {
            mood -= 8
            lines.append("The wage budget is below what the squad already earns. He will have to sell before he can sign anyone.")
        } else if Double(amounts.weeklyWages) >= Double(bill) * 1.15 {
            mood += 3
            lines.append("There is room on the wage bill to offer good contracts.")
        }

        // Facilities and the academy.
        let longTerm = split.normalized.facilities + split.normalized.youth
        if longTerm >= 15 {
            if personality == .loyal || personality == .levelHeaded || owner.recruitmentPolicy == .youth {
                mood += 3
                lines.append("He likes the investment in the training ground and the academy.")
            } else if personality == .ambitious {
                mood -= 2
                lines.append("He would rather that facilities money went on players now.")
            }
        }

        // The target against the squad.
        let rank = ownerSquadRank
        let limit = objective.lowestAcceptablePosition(teams: rank.of)
        let gap = rank.rank - limit
        if gap >= 6 {
            mood -= 10
            lines.append("He thinks \(objective.rawValue.lowercased()) is unrealistic: the squad is only the \(rank.rank)\(standingSuffix(rank.rank)) best in the division.")
        } else if gap >= 3 {
            mood -= 4
            lines.append("\(objective.rawValue) is a stretch for a squad ranked \(rank.rank)\(standingSuffix(rank.rank)). He will need luck or backing.")
        } else if gap <= -4 {
            mood += 3
            lines.append("He is comfortable with \(objective.rawValue.lowercased()). Perhaps too comfortable.")
        } else {
            mood += 2
            lines.append("He calls \(objective.rawValue.lowercased()) a fair target for this squad.")
        }
        return (managerMoodChange(mood), lines)
    }

    /// Agrees the budget and target. Returns what the manager said.
    @discardableResult
    public func holdBoardMeeting(split: BoardSplit, objective: SeasonObjective) -> String {
        guard let idx = ownerClubIndex else { return "" }
        let s = split.normalized
        let view = managerViewOfMeeting(split: s, objective: objective)
        let amounts = boardMeetingAmounts(s)
        let pot = boardMeetingPot

        clubs[idx].finances.transferBudget = amounts.transfer
        clubs[idx].finances.wageBudget = max(1, amounts.weeklyWages)
        owner.facilitiesFund = amounts.facilities
        owner.youthFund = amounts.youth
        owner.youthFundMonthly = amounts.youth / max(1, ownerMonthsLeftInSeason)
        let footballShare = max(1, s.transfer + s.wages)
        owner.budgetAllocation = BudgetAllocation(transferBudgetPercent: s.transfer * 100 / footballShare,
                                                  wageBudgetPercent: 100 - s.transfer * 100 / footballShare)
        owner.seasonObjective = objective
        owner.boardSplit = s
        owner.lastBoardPot = pot
        owner.boardMeetingDue = false
        owner.lastBoardMeetingKey = ownerBoardMeetingKey
        if ownerHasManager {
            owner.managerSatisfaction = max(0, min(100, owner.managerSatisfaction + view.mood))
        }
        let manager = clubs[idx].manager
        let verdict = view.mood >= 5 ? "\(manager) leaves the meeting delighted."
            : view.mood >= 0 ? "\(manager) accepts the plan."
            : view.mood >= -8 ? "\(manager) is unhappy with the plan."
            : "\(manager) storms out of the meeting."
        let reaction = ([verdict] + view.lines).joined(separator: " ")
        owner.lastMeetingReaction = reaction
        addNews(headline: "Board Meeting: Budget Agreed",
                body: "Transfers \(Player.formatCurrency(amounts.transfer)), wages \(Player.formatCurrency(amounts.weeklyWages)) a week, facilities \(Player.formatCurrency(amounts.facilities)), academy \(Player.formatCurrency(amounts.youth)). Target: \(objective.rawValue.lowercased()). \(reaction)",
                category: .board, sender: "Board Secretary")
        checkManagerResignationAfterMeeting()
        try? SaveManager.shared.autoSave(gameState: self)
        return reaction
    }

    /// A manager pushed past breaking point at a meeting resigns.
    private func checkManagerResignationAfterMeeting() {
        guard let idx = ownerClubIndex, ownerHasManager,
              owner.managerSatisfaction <= (owner.managerContract?.personality.resignationThreshold ?? 15) else { return }
        let outgoing = clubs[idx].manager
        owner.managerContract = nil
        clubs[idx].manager = "Interim Manager"
        owner.managerRating = 45
        owner.managerSatisfaction = 55
        owner.ultimatum = nil
        adjustFans(-6, reason: "Manager walked out")
        addNews(headline: "\(outgoing) Resigns",
                body: "\(outgoing) has resigned after the board meeting, saying he cannot work under these conditions. Appoint a successor from the Manager screen.",
                category: .board, sender: "Owner's Office")
    }

    private func standingSuffix(_ n: Int) -> String {
        if (11...13).contains(n % 100) { return "th" }
        switch n % 10 {
        case 1: return "st"
        case 2: return "nd"
        case 3: return "rd"
        default: return "th"
        }
    }

    // MARK: Facilities from the fund

    /// Pays for a facility upgrade: the facilities fund first, the rest from
    /// club cash. Returns false if the club cannot pay.
    @discardableResult
    public func ownerPayForFacility(cost: Int) -> Bool {
        guard let idx = ownerClubIndex, cost > 0, clubs[idx].finances.balance >= cost else { return false }
        clubs[idx].finances.balance -= cost
        seasonLedger?.transfers += cost
        owner.facilitiesFund = max(0, owner.facilitiesFund - cost)
        return true
    }

    // MARK: Monthly report and the academy fund

    private func recordOwnerMonthIfNeeded(idx: Int) {
        let month = String(season.currentDate.prefix(7))
        let balance = clubs[idx].finances.balance
        guard !owner.reportMonth.isEmpty else {
            owner.reportMonth = month
            owner.reportStartLedger = seasonLedger
            owner.reportStartBalance = balance
            return
        }
        guard month != owner.reportMonth else { return }

        // The academy's month: the youth fund pays for coaching, and the
        // teenagers get an extra chance to improve.
        spendYouthFund(idx: idx)
        let closing = clubs[idx].finances.balance

        let ledger = seasonLedger ?? FinanceLedger(startingBalance: closing)
        var start = owner.reportStartLedger ?? FinanceLedger(startingBalance: ledger.startingBalance)
        if start.startingBalance != ledger.startingBalance { start = FinanceLedger(startingBalance: ledger.startingBalance) }

        var income: [ReportLine] = []
        var spending: [ReportLine] = []
        func add(_ name: String, _ now: Int, _ before: Int, into list: inout [ReportLine]) {
            let amount = now - before
            if amount != 0 { list.append(ReportLine(name: name, amount: amount)) }
        }
        add("TV and broadcasting", ledger.broadcasting, start.broadcasting, into: &income)
        add("Sponsors", ledger.commercial, start.commercial, into: &income)
        add("Shirts and merchandise", ledger.merchandise, start.merchandise, into: &income)
        add("Tickets", ledger.matchday, start.matchday, into: &income)
        add("Prize money", ledger.prizeMoney, start.prizeMoney, into: &income)
        add("Player sales", ledger.playerSales, start.playerSales, into: &income)
        add("Your investment", ledger.ownerInvestment, start.ownerInvestment, into: &income)
        add("Bank loans", ledger.loansReceived, start.loansReceived, into: &income)
        add("Wages", ledger.wages, start.wages, into: &spending)
        add("Transfers and facilities", ledger.transfers, start.transfers, into: &spending)
        add("Loan repayments", ledger.loanRepayments, start.loanRepayments, into: &spending)
        let recorded = income.reduce(0) { $0 + $1.amount } - spending.reduce(0) { $0 + $1.amount }
        let other = (closing - owner.reportStartBalance) - recorded
        if other > 0 {
            income.append(ReportLine(name: "Other income", amount: other))
        } else if other < 0 {
            spending.append(ReportLine(name: "Running costs, staff, stadium and academy", amount: -other))
        }

        let value = clubValuation
        owner.monthlyReports.append(OwnerMonthlyReport(
            id: UUID(), month: owner.reportMonth, title: Self.ownerMonthTitle(owner.reportMonth),
            income: income, spending: spending, closingBalance: closing, debt: owner.totalDebt,
            valuation: value, supporterMood: owner.supporterConfidence))
        if owner.monthlyReports.count > 24 { owner.monthlyReports.removeFirst(owner.monthlyReports.count - 24) }
        owner.valuationHistory.append(ValuationPoint(month: owner.reportMonth, value: value))
        if owner.valuationHistory.count > 60 { owner.valuationHistory.removeFirst(owner.valuationHistory.count - 60) }

        owner.reportMonth = month
        owner.reportStartLedger = seasonLedger
        owner.reportStartBalance = closing
    }

    /// "2026-09" → "September 2026".
    static func ownerMonthTitle(_ month: String) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM"
        f.locale = Locale(identifier: "en_US_POSIX")
        guard let date = f.date(from: month) else { return month }
        let out = DateFormatter()
        out.dateFormat = "MMMM yyyy"
        return out.string(from: date)
    }

    private func spendYouthFund(idx: Int) {
        guard owner.youthFund > 0 else { return }
        let spend = min(owner.youthFund, max(owner.youthFundMonthly, owner.youthFund / max(1, ownerMonthsLeftInSeason)))
        guard spend > 0 else { return }
        owner.youthFund -= spend
        clubs[idx].finances.balance -= spend
        let fullEffect = max(50_000, SponsorMarket.divisionScale(level: clubs[idx].leagueTier.level) / 20)
        let chance = min(0.5, Double(spend) / Double(fullEffect) * 0.25)
        let level = min(5, clubs[idx].trainingFacilityLevel + 1)
        var improved: [String] = []
        for p in clubs[idx].players.indices where clubs[idx].players[p].age < 21 {
            guard Double.random(in: 0..<1) < chance else { continue }
            if clubs[idx].players[p].applyMonthlyTraining(trainingLevel: level) > 0 {
                improved.append("\(clubs[idx].players[p].fullName) (\(clubs[idx].players[p].overall))")
            }
        }
        addNews(headline: "Academy Report",
                body: "The academy spent \(Player.formatCurrency(spend)) of its fund this month on coaching and sports science. \(improved.isEmpty ? "No youngster made a breakthrough." : "Improved: " + improved.joined(separator: ", ") + ".") \(Player.formatCurrency(owner.youthFund)) is left for the season.",
                category: .general, sender: "Academy Director")
    }

    // MARK: Supporters: protests and celebrations

    /// Bad results, dear tickets and a falling mood bring supporters out.
    private func reviewOwnerFanEvents() {
        guard ownerClubIndex != nil, owner.dilemma == nil, ownerDaysSince(owner.lastFanEventDate) >= 42 else { return }
        let recent = ownerLeagueResults.suffix(5)
        let wins = recent.filter { $0 == "W" }.count
        let mood = owner.supporterConfidence
        let priced = owner.ticketPricing == .premium && mood < 45 && recent.count >= 4 && wins <= 1
        guard mood < 30 || priced else { return }
        owner.lastFanEventDate = season.currentDate
        owner.boycottWeeks = 3
        let reason = priced ? "Premium ticket prices and poor results" : "Results, investment and the direction of the club"
        owner.dilemma = OwnerDilemma(
            kind: .protest,
            headline: "Supporters Protest",
            detail: "\(reason) have brought hundreds of supporters to the gates with banners against the board. Some are staying away from home games. They want an answer.",
            createdDate: season.currentDate)
        adjustFans(-2, reason: "Supporters' protest")
        addNews(headline: "Fans Protest Against the Board",
                body: "\(reason) have sparked a protest outside the ground. Crowds will be down until it is resolved. Answer it in the Boardroom.",
                category: .board, sender: "Supporters' Trust")
    }

    /// Crowds shrink in a boycott and swell during a celebration.
    public var ownerGateFactor: Double {
        var factor = 1.0
        if owner.boycottWeeks > 0 { factor *= 0.8 }
        if owner.celebrationWeeks > 0 { factor *= 1.06 }
        return factor
    }

    /// The answers to the waiting dilemma.
    public var ownerDilemmaOptions: [OwnerDilemmaOption] {
        guard let dilemma = owner.dilemma, let club = userClub else { return [] }
        let scale = SponsorMarket.divisionScale(level: club.leagueTier.level)
        switch dilemma.kind {
        case .protest:
            let pledge = ownerProtestPledge
            var options = [
                OwnerDilemmaOption(id: "cut", title: "Cut ticket prices", detail: "Tickets become affordable. Less gate money, a big lift in goodwill."),
                OwnerDilemmaOption(id: "meet", title: "Meet the supporters' trust", detail: "Listening calms things a little. Costs nothing.")
            ]
            if owner.personalWealth >= pledge {
                options.append(OwnerDilemmaOption(id: "invest", title: "Invest \(Player.formatCurrency(pledge)) of your own money",
                                                  detail: "Put your money where your mouth is. Most of it goes to the transfer budget."))
            }
            options.append(OwnerDilemmaOption(id: "ignore", title: "Ignore them", detail: "The protest grows and the boycott lasts longer."))
            return options
        case .celebration:
            return [
                OwnerDilemmaOption(id: "parade", title: "Open-top bus parade (\(Player.formatCurrency(max(20_000, scale / 40))))",
                                   detail: "A day the town will remember. Shirt sales boom for a month."),
                OwnerDilemmaOption(id: "gift", title: "Free scarves at the next home game (\(Player.formatCurrency(max(10_000, scale / 80))))",
                                   detail: "A thank-you the fans appreciate. A small lift in sales."),
                OwnerDilemmaOption(id: "quiet", title: "Keep it low-key", detail: "No cost. The fans enjoy it among themselves.")
            ]
        case .ultimatumFailed:
            let severance = owner.managerContract?.severance ?? 250_000
            return [
                OwnerDilemmaOption(id: "sack", title: "Sack \(club.manager) (\(Player.formatCurrency(severance)))",
                                   detail: "You said results or else. The supporters expect you to keep your word."),
                OwnerDilemmaOption(id: "chance", title: "One last chance", detail: "Two wins from the next three. The fans think you are weak."),
                OwnerDilemmaOption(id: "back", title: "Stand by him", detail: "He will be grateful. The supporters will not forget it.")
            ]
        }
    }

    /// What the owner would put in to answer a protest.
    var ownerProtestPledge: Int {
        guard let club = userClub else { return 500_000 }
        return max(500_000, SponsorMarket.divisionScale(level: club.leagueTier.level) / 4 / 100_000 * 100_000)
    }

    /// Answers the waiting dilemma. Returns what happened.
    @discardableResult
    public func resolveOwnerDilemma(_ optionId: String) -> String {
        guard let dilemma = owner.dilemma, let idx = ownerClubIndex else { return "" }
        let scale = SponsorMarket.divisionScale(level: clubs[idx].leagueTier.level)
        var outcome = ""
        switch (dilemma.kind, optionId) {
        case (.protest, "cut"):
            owner.ticketPricing = .affordable
            owner.boycottWeeks = 0
            adjustFans(8, reason: "Ticket prices cut")
            outcome = "Ticket prices are cut. The supporters' trust calls it a victory and the boycott is off."
        case (.protest, "meet"):
            owner.boycottWeeks = max(0, owner.boycottWeeks - 1)
            adjustFans(4, reason: "Meeting the supporters")
            outcome = "The meeting is frank but polite. Some supporters come back; others want to see action."
        case (.protest, "invest"):
            let pledge = ownerProtestPledge
            guard investInClub(pledge) else { return "You do not have that much." }
            owner.boycottWeeks = 0
            adjustFans(3, reason: "Answering the protest with investment")
            outcome = "\(Player.formatCurrency(pledge)) goes into the club. The banners come down."
        case (.protest, _):
            owner.boycottWeeks += 2
            adjustFans(-4, reason: "Ignoring the protest")
            outcome = "The board says nothing. The protest grows and more seats sit empty."
        case (.celebration, "parade"):
            let cost = max(20_000, scale / 40)
            clubs[idx].finances.balance -= cost
            owner.celebrationWeeks = 4
            adjustFans(6, reason: "Celebrations with the supporters")
            outcome = "Tens of thousands line the streets for the parade. Shirt sales soar."
        case (.celebration, "gift"):
            let cost = max(10_000, scale / 80)
            clubs[idx].finances.balance -= cost
            owner.celebrationWeeks = 2
            adjustFans(4, reason: "Celebrations with the supporters")
            outcome = "Every fan at the next game gets a scarf. A lovely touch, everyone says."
        case (.celebration, _):
            adjustFans(1, reason: "Celebrations with the supporters")
            outcome = "The club keeps its head down. The fans party anyway."
        case (.ultimatumFailed, "sack"):
            guard dismissManager() else { return "The club cannot pay the compensation." }
            outcome = "You kept your word. The manager has gone; appoint a successor from the Manager screen."
        case (.ultimatumFailed, "chance"):
            owner.ultimatum = ManagerUltimatum(matches: 3, winsNeeded: 2, startPlayed: ownerLeagueResults.count,
                                               issuedDate: season.currentDate)
            owner.managerSatisfaction = max(0, owner.managerSatisfaction - managerMoodChange(4))
            adjustFans(-3, reason: "Backing down on the ultimatum")
            outcome = "One last chance: two wins from the next three league games."
        case (.ultimatumFailed, _):
            owner.managerSatisfaction = min(100, owner.managerSatisfaction + 12)
            adjustFans(-6, reason: "Backing down on the ultimatum")
            outcome = "You stand by him. He is grateful; the supporters call it weakness."
        }
        owner.dilemma = nil
        addNews(headline: dilemma.headline, body: outcome, category: .board, sender: "Owner's Office")
        try? SaveManager.shared.autoSave(gameState: self)
        return outcome
    }

    // MARK: Backing or threatening the manager

    /// A public vote of confidence. The first helps; by the third it is the
    /// kiss of death and everyone knows it.
    @discardableResult
    public func voteOfConfidence() -> String {
        guard let idx = ownerClubIndex, ownerHasManager else { return "There is no permanent manager to back." }
        owner.votesOfConfidence += 1
        let name = clubs[idx].manager
        let recent = ownerLeagueResults.suffix(5)
        let poorForm = recent.filter { $0 == "L" }.count >= 3
        let text: String
        switch owner.votesOfConfidence {
        case 1:
            owner.managerSatisfaction = min(100, owner.managerSatisfaction + managerMoodChange(10))
            if poorForm { adjustFans(-1, reason: "Backing the manager") }
            text = "You give \(name) your full backing in public. He is grateful and the dressing room notices."
        case 2:
            owner.managerSatisfaction = min(100, owner.managerSatisfaction + managerMoodChange(5))
            if poorForm { adjustFans(-2, reason: "Backing the manager") }
            text = "A second vote of confidence. \(name) appreciates it, but the press start counting."
        default:
            adjustFans(-2, reason: "Backing the manager")
            text = "The dreaded vote of confidence. Nobody believes it any more, \(name) included."
        }
        addNews(headline: "Chairman Backs \(name)", body: text, category: .board, sender: "Owner's Office")
        try? SaveManager.shared.autoSave(gameState: self)
        return text
    }

    /// Win two of the next four league games, or face the sack.
    @discardableResult
    public func issueUltimatum() -> String {
        guard let idx = ownerClubIndex, ownerHasManager else { return "There is no permanent manager." }
        guard owner.ultimatum == nil else { return "An ultimatum is already running." }
        owner.ultimatum = ManagerUltimatum(matches: 4, winsNeeded: 2, startPlayed: ownerLeagueResults.count,
                                           issuedDate: season.currentDate)
        owner.managerSatisfaction = max(0, owner.managerSatisfaction - managerMoodChange(8))
        adjustFans(3, reason: "Ultimatum to the manager")
        let name = clubs[idx].manager
        let text = "\(name) must win two of the next four league games. The supporters approve; \(name) is under no illusions."
        addNews(headline: "Ultimatum for \(name)", body: text, category: .board, sender: "Owner's Office")
        try? SaveManager.shared.autoSave(gameState: self)
        return text
    }

    /// Wins so far, and games left, in the running ultimatum.
    public var ultimatumProgress: (wins: Int, played: Int)? {
        guard let u = owner.ultimatum else { return nil }
        let since = ownerLeagueResults.dropFirst(u.startPlayed)
        return (since.filter { $0 == "W" }.count, since.count)
    }

    private func checkUltimatum() {
        guard let u = owner.ultimatum, let progress = ultimatumProgress, let club = userClub else { return }
        if progress.wins >= u.winsNeeded {
            owner.ultimatum = nil
            owner.managerSatisfaction = min(100, owner.managerSatisfaction + 6)
            adjustFans(2, reason: "Manager answered the ultimatum")
            addNews(headline: "\(club.manager) Answers the Ultimatum",
                    body: "\(progress.wins) wins from \(progress.played). The pressure is off, for now.",
                    category: .board, sender: "Owner's Office")
        } else if progress.played >= u.matches || u.winsNeeded - progress.wins > u.matches - progress.played {
            owner.ultimatum = nil
            addNews(headline: "\(club.manager) Fails the Ultimatum",
                    body: "Only \(progress.wins) win\(progress.wins == 1 ? "" : "s") when \(u.winsNeeded) were demanded. The decision is yours.",
                    category: .board, sender: "Owner's Office")
            if owner.dilemma == nil {
                owner.dilemma = OwnerDilemma(
                    kind: .ultimatumFailed,
                    headline: "Ultimatum Failed",
                    detail: "\(club.manager) needed \(u.winsNeeded) wins and managed \(progress.wins). The press are camped outside. Do you keep your word?",
                    createdDate: season.currentDate)
            }
        }
    }

    // MARK: Chairman's press conference

    /// The question for the chairman after a notable match: a derby, a cup
    /// or European night, a thrashing either way, or a run of form.
    public func ownerPressQuestion(for fixture: Fixture) -> String? {
        guard gameMode == .createClub, fixture.isPlayed, let uid = userClubId,
              fixture.involves(clubId: uid), !answeredPressFixtureIds.contains(fixture.id),
              let result = fixture.result, let opponentId = fixture.opponentId(for: uid),
              let club = userClub else { return nil }
        let opponent = clubName(for: opponentId)
        let outcome = result.outcomeLetter(for: uid)
        let isHome = fixture.homeClubId == uid
        let margin = isHome ? result.homeGoals - result.awayGoals : result.awayGoals - result.homeGoals
        let recent = ownerLeagueResults.suffix(4)
        let crisis = recent.filter { $0 == "L" }.count >= 3
        let flying = recent.count >= 3 && recent.suffix(3).allSatisfy { $0 == "W" }
        if let derby = rivalry(between: uid, and: opponentId)?.name {
            return outcome == "W" ? "Chairman, the \(derby) is yours. What does tonight mean to you?"
                : outcome == "L" ? "Chairman, losing the \(derby) hurts. Does \(club.manager) still have your confidence?"
                : "A draw in the \(derby). Are you satisfied?"
        }
        if fixture.isEuropean {
            return outcome == "W" ? "A famous European night against \(opponent). How far can this club go?"
                : "Europe against \(opponent). Is the club ready for this stage?"
        }
        if fixture.isCupTie {
            return outcome == "W" ? "Through in the cup against \(opponent). Is silverware the target now?"
                : "Out of the cup to \(opponent). Is that acceptable?"
        }
        if margin <= -3 { return "Beaten heavily by \(opponent). Is \(club.manager)'s job safe?" }
        if margin >= 3 { return "A thumping win over \(opponent). Is this what your money buys?" }
        if crisis { return "Three defeats in four. Is \(club.manager) the man to turn it round?" }
        if flying { return "Three wins in a row. Will you back the manager in the transfer market?" }
        return nil
    }

    /// The chairman's answer. Returns how it went down.
    public func answerOwnerPress(fixtureId: UUID, tone: OwnerPressTone) -> String {
        guard gameMode == .createClub, let uid = userClubId, let club = userClub,
              let fixture = season.fixtures.first(where: { $0.id == fixtureId }),
              let result = fixture.result, !answeredPressFixtureIds.contains(fixtureId) else { return "" }
        answeredPressFixtureIds.append(fixtureId)
        if answeredPressFixtureIds.count > 12 { answeredPressFixtureIds.removeFirst(answeredPressFixtureIds.count - 12) }
        let outcome = result.outcomeLetter(for: uid)
        let crisis = ownerLeagueResults.suffix(4).filter { $0 == "L" }.count >= 3
        let derby = fixture.opponentId(for: uid).flatMap { rivalry(between: uid, and: $0) } != nil
        switch tone {
        case .backManager:
            owner.managerSatisfaction = min(100, owner.managerSatisfaction + managerMoodChange(4))
            if crisis || outcome == "L" {
                adjustFans(-2, reason: "Chairman's press conference")
                return "\(club.manager) appreciates the backing. Supporters wanted to hear you were angry."
            }
            adjustFans(1, reason: "Chairman's press conference")
            return "You praise \(club.manager)'s work. He walks a little taller this week."
        case .demandMore:
            if outcome == "W" {
                owner.managerSatisfaction = max(0, owner.managerSatisfaction - managerMoodChange(2))
                return "Demanding more after a win raises eyebrows. \(club.manager) takes it as a slight."
            }
            owner.managerSatisfaction = max(0, owner.managerSatisfaction - managerMoodChange(4))
            adjustFans(3, reason: "Chairman's press conference")
            return "You say this is not good enough. Supporters agree; \(club.manager) feels the heat."
        case .praiseFans:
            adjustFans(derby && outcome == "W" ? 4 : 2, reason: "Chairman's press conference")
            return "You thank the supporters for their backing. It goes down well in the stands."
        case .noComment:
            if crisis { adjustFans(-1, reason: "Chairman's press conference") }
            return "You keep your counsel. The headlines move on."
        }
    }

    // MARK: Sponsors: haggling

    /// Asks a sponsor for more money. They may agree, hold firm or walk away.
    @discardableResult
    public func counterSponsorOffer(_ id: UUID, raisePercent: Int) -> String {
        guard let idx = pendingSponsorOffers.firstIndex(where: { $0.id == id }), let club = userClub else {
            return "That offer is no longer available."
        }
        var offer = pendingSponsorOffers[idx]
        let base: Double = raisePercent <= 10 ? 0.7 : raisePercent <= 20 ? 0.45 : 0.25
        let chance = base + Double(club.reputation - 50) / 200.0 - Double(offer.rounds) * 0.15
        offer.rounds += 1
        if Double.random(in: 0..<1) < chance {
            offer.annualValue = max(5_000, Int(Double(offer.annualValue) * (1 + Double(raisePercent) / 100) / 5_000) * 5_000)
            pendingSponsorOffers[idx] = offer
            return "\(offer.sponsorName) agree to \(Player.formatCurrency(offer.annualValue)) a year. Accept it to sign."
        }
        if Double.random(in: 0..<1) < 0.3 + Double(offer.rounds - 1) * 0.25 {
            pendingSponsorOffers.remove(at: idx)
            addNews(headline: "\(offer.sponsorName) Pull Out",
                    body: "\(offer.sponsorName) felt the club asked too much and have taken their money elsewhere.",
                    category: .board, sender: "Commercial Director")
            return "\(offer.sponsorName) feel the club asked too much and have walked away."
        }
        pendingSponsorOffers[idx] = offer
        return "\(offer.sponsorName) will not go higher. Their offer of \(Player.formatCurrency(offer.annualValue)) a year still stands."
    }

    // MARK: Kit supplier

    private static let kitSuppliers = ["Kestrel Athletic", "Northline Kit Co.", "Vanta Sport", "Halden Apparel",
                                       "Orion Teamwear", "Pellar", "Strata Sports", "Zenith Sportswear"]

    /// Three suppliers bid: one big fixed fee, one balanced, one betting on shirt sales.
    func openKitTender() {
        guard let club = userClub else { return }
        let factor = 0.6 + Double(max(0, min(100, club.reputation))) / 125.0
        let base = Double(SponsorMarket.divisionScale(level: club.leagueTier.level)) * 0.3 * factor
        let names = Self.kitSuppliers.shuffled()
        let shapes: [(fee: Double, royalty: Int)] = [(1.25, 4), (1.0, 12), (0.65, 24)]
        owner.kitOffers = shapes.enumerated().map { index, shape in
            KitOffer(supplier: names[index % names.count],
                     annualFee: max(10_000, Int(base * shape.fee * Double.random(in: 0.9...1.1) / 5_000) * 5_000),
                     royaltyPercent: shape.royalty,
                     years: Int.random(in: 2...4))
        }
        addNews(headline: "Kit Suppliers Bid for the Club",
                body: "Three suppliers want to make the club's shirts: a big fixed fee, a balanced deal, or a smaller fee with a bigger share of shirt sales. Compare them under Sponsors.",
                category: .board, sender: "Commercial Director")
    }

    /// What a kit deal would pay a year, fee plus royalty on current sales.
    public func kitOfferAnnualValue(_ offer: KitOffer) -> Int {
        guard let club = userClub else { return offer.annualFee }
        return offer.annualFee + club.finances.merchandiseIncome * offer.royaltyPercent / 100
    }

    @discardableResult
    public func signKitOffer(_ id: UUID) -> String {
        guard let idx = ownerClubIndex, let offer = owner.kitOffers.first(where: { $0.id == id }) else {
            return "That offer is no longer available."
        }
        if let old = owner.kitDeal {
            clubs[idx].finances.sponsorshipIncome = max(0, clubs[idx].finances.sponsorshipIncome - old.annualFee)
        }
        owner.kitDeal = KitDeal(supplier: offer.supplier, annualFee: offer.annualFee,
                                royaltyPercent: offer.royaltyPercent, yearsRemaining: offer.years)
        clubs[idx].finances.sponsorshipIncome += offer.annualFee
        owner.kitOffers = []
        addNews(headline: "\(offer.supplier) to Make the Kit",
                body: "A \(offer.years)-season deal: \(Player.formatCurrency(offer.annualFee)) a year plus \(offer.royaltyPercent)% extra on shirt and merchandise sales.",
                category: .board, sender: "Commercial Director")
        unlockOwnerMilestone(id: "commercial_partner")
        try? SaveManager.shared.autoSave(gameState: self)
        return "\(offer.supplier) will make the club's kit for \(offer.years) seasons."
    }

    /// Pushes a supplier for a bigger fee.
    @discardableResult
    public func negotiateKitOffer(_ id: UUID) -> String {
        guard let club = userClub, let idx = owner.kitOffers.firstIndex(where: { $0.id == id }) else {
            return "That offer is no longer available."
        }
        var offer = owner.kitOffers[idx]
        let chance = 0.55 + Double(club.reputation - 50) / 200.0 - Double(offer.rounds) * 0.2
        offer.rounds += 1
        if Double.random(in: 0..<1) < chance {
            offer.annualFee = Int(Double(offer.annualFee) * 1.1 / 5_000) * 5_000
            owner.kitOffers[idx] = offer
            return "\(offer.supplier) raise the fee to \(Player.formatCurrency(offer.annualFee)) a year."
        }
        if Double.random(in: 0..<1) < 0.3 + Double(offer.rounds - 1) * 0.2 {
            owner.kitOffers.remove(at: idx)
            return "\(offer.supplier) have withdrawn from the tender."
        }
        owner.kitOffers[idx] = offer
        return "\(offer.supplier) will not improve their offer."
    }

    // MARK: Takeover haggling

    /// Asks the bidder for more. They may raise, make a final offer or walk.
    @discardableResult
    public func counterTakeover() -> String {
        guard var offer = pendingTakeover else { return "There is no bid on the table." }
        offer.rounds += 1
        let ask = Int(Double(offer.amount) * 1.1)
        if offer.amount >= offer.ceiling {
            if Double.random(in: 0..<1) < 0.35 + Double(offer.rounds) * 0.15 {
                pendingTakeover = nil
                addNews(headline: "Takeover Talks Collapse",
                        body: "\(offer.bidder.capitalized) have walked away after the club asked for more.",
                        category: .board, sender: "Owner's Office")
                return "\(offer.bidder.capitalized) have walked away."
            }
            pendingTakeover = offer
            return "\(offer.bidder.capitalized) say \(Player.formatCurrency(offer.amount)) is their final offer."
        }
        if ask <= offer.ceiling {
            offer.amount = ask
            pendingTakeover = offer
            return "\(offer.bidder.capitalized) raise their bid to \(Player.formatCurrency(ask))."
        }
        offer.amount = offer.ceiling
        pendingTakeover = offer
        return "\(offer.bidder.capitalized) go to \(Player.formatCurrency(offer.ceiling)) and say that is as far as they go."
    }

    /// A winter approach, at most once a season, for a club that has grown.
    private func considerMidSeasonTakeover() {
        guard owner.midSeasonTakeoverSeason != season.year, pendingTakeover == nil, !owner.isInAdministration else { return }
        owner.midSeasonTakeoverSeason = season.year
        let start = owner.valuationAtTakeover ?? clubValuation
        guard clubValuation > start, Double.random(in: 0..<1) < 0.25 else { return }
        let bidders = ["a Gulf investment fund", "an American sports group", "a local consortium",
                       "a private equity firm", "a former player's consortium", "a Far East holding company"]
        let amount = Int(Double(clubValuation) * Double.random(in: 1.0...1.25))
        let offer = TakeoverOffer(bidder: bidders.randomElement() ?? "a consortium", amount: amount)
        pendingTakeover = offer
        addNews(headline: "Takeover Approach",
                body: "\(offer.bidder.capitalized) have offered \(Player.formatCurrency(amount)) for the club in the middle of the season. Answer it in the Boardroom.",
                category: .board, sender: "Owner's Office")
    }

    // MARK: Stadium builds

    /// Ways to build a new ground: a season for a compact one, two for an arena.
    public var stadiumBuildOptions: [StadiumBuildOption] {
        guard let club = userClub, owner.stadiumProject == nil, club.stadiumCapacity < 90_000 else { return [] }
        let current = club.stadiumCapacity
        let shapes: [(title: String, factor: Double, weeks: Int)] = [
            ("Compact new ground", 1.35, 52), ("Modern stadium", 1.75, 78), ("Grand arena", 2.4, 104)
        ]
        var seen = Set<Int>()
        var options: [StadiumBuildOption] = []
        for shape in shapes {
            let raw = max(current + 5_000, Int(Double(current) * shape.factor))
            let capacity = min(90_000, raw / 500 * 500)
            guard capacity > current, !seen.contains(capacity) else { continue }
            seen.insert(capacity)
            let cost = (capacity - current) * 3_000 + capacity * 600
            options.append(StadiumBuildOption(title: shape.title, capacity: capacity, cost: cost,
                                              weeks: shape.weeks, deposit: cost / 4))
        }
        return options
    }

    /// Starts a build: a quarter down, the rest weekly while it goes up.
    @discardableResult
    public func startStadiumBuild(_ option: StadiumBuildOption, name: String) -> Bool {
        guard let idx = ownerClubIndex, owner.stadiumProject == nil,
              clubs[idx].finances.balance >= option.deposit else { return false }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let newName = trimmed.isEmpty || trimmed.count > 40 ? nil : trimmed
        clubs[idx].finances.balance -= option.deposit
        seasonLedger?.transfers += option.deposit
        owner.stadiumProject = StadiumProject(newCapacity: option.capacity, cost: option.cost, weeks: option.weeks,
                                              newName: newName, deposit: option.deposit)
        adjustFans(8, reason: "New stadium plans")
        addNews(headline: "New Stadium Approved",
                body: "Work begins on \(newName ?? "a new stadium"): \(option.capacity.formatted()) seats for \(Player.formatCurrency(option.cost)). \(Player.formatCurrency(option.deposit)) is paid now and \(Player.formatCurrency(option.weeklyInstalment)) a week during the \(option.seasons)-season build.",
                category: .board, sender: "Owner's Office")
        try? SaveManager.shared.autoSave(gameState: self)
        return true
    }

    /// What one more stand would add, for the Stadium screen.
    public var ownerExpansionPreview: (seats: Int, extraGatePerGame: Int, paybackGames: Int)? {
        guard let club = userClub else { return nil }
        let seats = max(1_500, Int(Double(club.stadiumCapacity) * 0.15))
        let extra = Int(Double(club.finances.matchdayIncome) * Double(seats) / Double(max(1, club.stadiumCapacity))
                        * owner.ticketPricing.revenueMultiplier)
        let payback = extra > 0 ? Int((Double(club.stadiumExpansionCost) / Double(extra)).rounded(.up)) : 0
        return (seats, extra, payback)
    }

    /// Adds a stand, paid from club cash.
    @discardableResult
    public func ownerExpandStadium() -> Bool {
        guard let idx = ownerClubIndex, owner.stadiumProject == nil else { return false }
        let cost = clubs[idx].stadiumExpansionCost
        guard clubs[idx].expandStadium() else { return false }
        seasonLedger?.transfers += cost
        adjustFans(3, reason: "A new stand")
        addNews(headline: "New Stand Opens",
                body: "\(clubs[idx].stadium) now holds \(clubs[idx].stadiumCapacity.formatted()). Bigger crowds mean bigger gates.",
                category: .board, sender: "Owner's Office")
        try? SaveManager.shared.autoSave(gameState: self)
        return true
    }

    // MARK: Deadline day for the owner

    /// The manager's late business on deadline day. Deals within his
    /// authority he does himself; bigger ones need the owner's yes before
    /// 11pm. Returns lines for the ticker.
    public func ownerDeadlineHour(_ hour: Int) -> [String] {
        guard let idx = ownerClubIndex else { return [] }
        let clock = String(format: "%02d:00", hour)
        let manager = clubs[idx].manager
        if hour >= Self.deadlineDayLastHour {
            if let request = pendingManagerRequest {
                pendingManagerRequest = nil
                owner.managerSatisfaction = max(0, owner.managerSatisfaction - managerMoodChange(5))
                return ["23:00 The deadline passes with the \(request.playerName) deal unsigned. \(manager) is fuming."]
            }
            return []
        }
        guard ownerHasManager, !owner.isInAdministration, pendingManagerRequest == nil, hour >= 10,
              Double.random(in: 0..<1) < (hour >= 18 ? 0.35 : 0.18),
              let deal = ownerLateDealTarget() else { return [] }
        let buyer = clubs[idx]
        let sellerName = clubs[deal.sellerIdx].name
        let limit = buyer.finances.transferBudget * owner.delegatedSpendPercent / 100
        if deal.fee <= limit && deal.fee <= buyer.finances.transferBudget
            && buyer.totalWeeklyWageBill + deal.wage <= buyer.finances.wageBudget {
            guard completeSigning(player: deal.player, buyerIdx: idx, sellerIdx: deal.sellerIdx,
                                  fee: deal.fee, wage: deal.wage, years: 3) else { return [] }
            clubs[idx].ensureTacticalIntegrity()
            addNews(headline: "\(manager) Signs \(deal.player.fullName)",
                    body: "A deadline-day deal: \(deal.player.fullName) joins from \(sellerName) for \(Player.formatCurrency(deal.fee)).",
                    category: .transfer, sender: manager)
            return ["\(clock) DONE DEAL: \(manager) signs \(deal.player.fullName) from \(sellerName) for \(Player.formatCurrency(deal.fee))."]
        }
        pendingManagerRequest = ManagerRequest(
            playerId: deal.player.id, playerName: deal.player.fullName,
            position: deal.player.primaryPosition.displayName, rating: deal.player.overall,
            sellerClubId: clubs[deal.sellerIdx].id, sellerName: sellerName,
            fee: deal.fee, wage: deal.wage, createdDate: season.currentDate)
        return ["\(clock) \(manager) wants \(deal.player.fullName) (\(deal.player.primaryPosition.displayName), rated \(deal.player.overall)) from \(sellerName) for \(Player.formatCurrency(deal.fee)). He needs your answer before 11pm."]
    }

    /// The best late upgrade the manager could find, at a deadline premium.
    private func ownerLateDealTarget() -> (player: Player, sellerIdx: Int, fee: Int, wage: Int)? {
        guard let buyerIdx = ownerClubIndex else { return nil }
        let buyer = clubs[buyerIdx]
        guard let weakest = buyer.startingXIPlayers.min(by: { $0.overall < $1.overall }) else { return nil }
        let category = weakest.primaryPosition.category
        let policy = owner.recruitmentPolicy
        let premium = Double.random(in: 1.15...1.45)
        var best: (player: Player, sellerIdx: Int, fee: Int, wage: Int)?
        for (sellerIdx, seller) in clubs.enumerated() where sellerIdx != buyerIdx && seller.players.count > 18 {
            guard rivalry(between: buyer.id, and: seller.id) == nil else { continue }
            for player in seller.players where !player.isOnLoan && player.injury == nil
                && player.primaryPosition.category == category
                && player.overall >= weakest.overall + 2 && player.age <= policy.maximumAge {
                let fee = Int(Double(max(player.value, 100_000)) * premium)
                let wage = max(player.wage, Player.calculateWage(overall: player.overall, age: player.age, tier: buyer.leagueTier))
                guard fee <= max(buyer.finances.transferBudget * 2, 0) else { continue }
                if player.overall > (best?.player.overall ?? -1) { best = (player, sellerIdx, fee, wage) }
            }
        }
        return best
    }

    /// The owner's players with live bids on deadline day.
    public var ownerLiveIncomingBids: [TransferOffer] {
        pendingTransferOffers.filter { $0.isIncoming && $0.isLive && !$0.isLoan }
    }
}
