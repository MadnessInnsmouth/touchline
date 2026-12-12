//
//  Development.swift
//  Touchline
//
//  Players develop during the season as well as over the summer: each month
//  on the training ground can add (or, for an out-of-form veteran, cost) a
//  point, and better facilities make the difference. A manager can ask the
//  board to invest in the training ground, the academy and the medical
//  department.
//

import Foundation

public enum FacilityKind: String, CaseIterable, Identifiable {
    case training, youth, medical

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .training: return "Training Ground"
        case .youth: return "Youth Academy"
        case .medical: return "Medical Department"
        }
    }

    public var effect: String {
        switch self {
        case .training: return "Players improve faster during the season and over the summer."
        case .youth: return "Better academy prospects with higher ceilings."
        case .medical: return "Injured players recover faster and pick up fewer training injuries."
        }
    }
}

extension GameState {

    // MARK: - Monthly training

    /// A month on every club's training ground. The user's club gets a
    /// report of who has moved.
    func applyMonthlyTraining() {
        var improved: [String] = []
        var declined: [String] = []
        // A local copy skips change tracking on every player write.
        var world = clubs
        for c in world.indices {
            let level = world[c].trainingFacilityLevel
            let isUsers = world[c].isUserClub
            for p in world[c].players.indices {
                let change = world[c].players[p].applyMonthlyTraining(trainingLevel: level)
                guard isUsers, change != 0 else { continue }
                let player = world[c].players[p]
                if change > 0 { improved.append("\(player.fullName) (\(player.overall))") }
                else { declined.append("\(player.fullName) (\(player.overall))") }
            }
        }
        clubs = world
        guard !improved.isEmpty || !declined.isEmpty else { return }
        var lines: [String] = []
        if !improved.isEmpty { lines.append("Improved: " + improved.joined(separator: ", ") + ".") }
        if !declined.isEmpty { lines.append("Gone backwards: " + declined.joined(separator: ", ") + ".") }
        addNews(
            headline: "Monthly Training Report",
            body: lines.joined(separator: " ") + " Good form and better facilities speed up development.",
            category: .general,
            sender: "First-Team Coach"
        )
    }

    // MARK: - Monthly finance report

    /// A statement for the month just gone: every line of income and
    /// spending, the season so far, and where the club stands now.
    func sendMonthlyFinanceReport() {
        guard let club = userClub, let ledger = seasonLedger else { return }
        // A new season's accounts start again from zero.
        let previous = lastFinanceSnapshot.flatMap { $0.startingBalance == ledger.startingBalance ? $0 : nil }
            ?? FinanceLedger(startingBalance: ledger.startingBalance)
        lastFinanceSnapshot = ledger

        func money(_ v: Int) -> String { Player.formatCurrency(v) }
        func line(_ name: String, _ now: Int, _ before: Int) -> String? {
            let month = now - before
            return month == 0 ? nil : "\(name): \(money(month))"
        }
        let income = [
            line("Broadcasting", ledger.broadcasting, previous.broadcasting),
            line("Commercial", ledger.commercial, previous.commercial),
            line("Merchandise", ledger.merchandise, previous.merchandise),
            line("Matchday", ledger.matchday, previous.matchday),
            line("Prize money", ledger.prizeMoney, previous.prizeMoney),
            line("Player sales", ledger.playerSales, previous.playerSales),
            line("Owner investment", ledger.ownerInvestment, previous.ownerInvestment),
            line("Loans received", ledger.loansReceived, previous.loansReceived)
        ].compactMap { $0 }
        let spending = [
            line("Wages", ledger.wages, previous.wages),
            line("Transfers and facilities", ledger.transfers, previous.transfers),
            line("Loan repayments", ledger.loanRepayments, previous.loanRepayments)
        ].compactMap { $0 }
        let monthIncome = ledger.recordedIncome - previous.recordedIncome
        let monthSpending = ledger.recordedExpenses - previous.recordedExpenses
        let net = monthIncome - monthSpending

        let f = club.finances
        let wageShare = f.wageBudget > 0 ? Int(Double(f.currentWageBill) / Double(f.wageBudget) * 100) : 0
        var body: [String] = []
        body.append("INCOME THIS MONTH: \(money(monthIncome))")
        body.append(contentsOf: income.map { "• \($0)" })
        body.append("")
        body.append("SPENDING THIS MONTH: \(money(monthSpending))")
        body.append(contentsOf: spending.map { "• \($0)" })
        body.append("")
        body.append("NET FOR THE MONTH: \(net >= 0 ? "+" : "")\(money(net))")
        body.append("")
        body.append("SEASON SO FAR")
        body.append("• Income: \(money(ledger.recordedIncome))")
        body.append("• Spending: \(money(ledger.recordedExpenses))")
        body.append("• Operating profit (football income less wages): \(money(ledger.operatingProfit))")
        body.append("")
        body.append("WHERE WE STAND")
        body.append("• Bank balance: \(money(f.balance)) (\(money(ledger.startingBalance)) at the start of the season)")
        body.append("• Transfer budget: \(money(f.transferBudget))")
        body.append("• Wage bill: \(money(f.currentWageBill))/w, \(wageShare)% of the recommended \(money(f.wageBudget))/w")
        if userInstallmentsOwed > 0 {
            body.append("• Transfer installments still to pay: \(money(userInstallmentsOwed))")
        }
        addNews(
            headline: "Monthly Finance Report: \(net >= 0 ? "Up" : "Down") \(money(abs(net)))",
            body: body.joined(separator: "\n"),
            category: .finance,
            sender: "Finance Director"
        )
    }

    // MARK: - Facilities

    public func facilityLevel(_ kind: FacilityKind) -> Int {
        guard let club = userClub else { return 0 }
        switch kind {
        case .training: return club.trainingFacilityLevel
        case .youth: return club.youthAcademyLevel
        case .medical: return club.medicalFacilityLevel
        }
    }

    public func facilityUpgradeCost(_ kind: FacilityKind) -> Int {
        guard let club = userClub else { return 0 }
        switch kind {
        case .training: return club.trainingUpgradeCost
        case .youth: return club.academyUpgradeCost
        case .medical: return club.medicalUpgradeCost
        }
    }

    /// The manager asks the board to invest in a facility. They agree if
    /// the money is there (from the transfer budget for the training ground
    /// and academy, the bank for the medical department).
    @discardableResult
    public func requestFacilityUpgrade(_ kind: FacilityKind) -> String {
        guard let idx = clubs.firstIndex(where: { $0.isUserClub }) else { return "You do not have a club." }
        let level = facilityLevel(kind)
        guard level < 5 else { return "The \(kind.title.lowercased()) is already the best there is." }
        let cost = facilityUpgradeCost(kind)
        let done: Bool
        switch kind {
        case .training: done = clubs[idx].upgradeTrainingGround()
        case .youth: done = clubs[idx].upgradeYouthAcademy()
        case .medical: done = clubs[idx].upgradeMedicalFacilities()
        }
        guard done else {
            let source = kind == .medical ? "bank balance" : "transfer budget"
            return "The board can't fund it: the \(Player.formatCurrency(cost)) upgrade is more than the \(source) allows."
        }
        seasonLedger?.transfers += cost
        addNews(
            headline: "\(kind.title) Upgraded",
            body: "The board have approved \(Player.formatCurrency(cost)) to take the \(kind.title.lowercased()) to level \(level + 1). \(kind.effect)",
            category: .board,
            sender: "The Board"
        )
        return "Approved. The \(kind.title.lowercased()) is now level \(level + 1)."
    }

    // MARK: - Stadium expansion

    /// Seats a new stand would add.
    public var stadiumExpansionSeats: Int {
        guard let club = userClub else { return 0 }
        return max(1_500, Int(Double(club.stadiumCapacity) * 0.15))
    }

    /// Roughly how much more each home game would bring in after expanding.
    public var stadiumExpansionExtraGate: Int {
        guard let club = userClub, club.stadiumCapacity > 0 else { return 0 }
        return Int(Double(club.finances.matchdayIncome) * Double(stadiumExpansionSeats) / Double(club.stadiumCapacity))
    }

    /// The manager asks the board for a new stand: paid from the bank, and
    /// every home game after it earns more. The board won't go into the red
    /// for it, and a club that can't fill its ground won't build more seats.
    @discardableResult
    public func requestStadiumExpansion() -> String {
        guard let idx = clubs.firstIndex(where: { $0.isUserClub }) else { return "You do not have a club." }
        let club = clubs[idx]
        let cost = club.stadiumExpansionCost
        if club.finances.averageAttendancePct < 0.75 {
            return "The board say no: the ground is only \(Int(club.finances.averageAttendancePct * 100))% full on average. Fill it first."
        }
        if club.stadiumCapacity >= 120_000 {
            return "The stadium is as big as the board will ever go."
        }
        let seats = stadiumExpansionSeats
        let extra = stadiumExpansionExtraGate
        guard clubs[idx].expandStadium() else {
            return "The board can't fund it: the \(Player.formatCurrency(cost)) build is more than the bank balance allows."
        }
        addNews(
            headline: "New Stand Opens at \(club.stadium)",
            body: "The board approved \(Player.formatCurrency(cost)) for a new stand. \(club.stadium) now holds \(clubs[idx].stadiumCapacity.formatted()), \(seats.formatted()) more than before, worth about \(Player.formatCurrency(extra)) more at every home game. A bigger, louder crowd, too.",
            category: .board,
            sender: "The Board"
        )
        return "Approved. \(club.stadium) now holds \(clubs[idx].stadiumCapacity.formatted())."
    }
}
