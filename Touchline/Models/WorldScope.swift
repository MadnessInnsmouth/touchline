//
//  WorldScope.swift
//  Touchline
//
//  Which countries' club football is in the game: every country with
//  league data, Europe, the Americas, Asia and Australia. Matches outside
//  the manager's own league are played by the quick simulation, which is
//  what makes a world this size affordable.
//

import Foundation

extension LeagueCountry {
    /// Whether this country's club leagues are part of the world.
    public var hasClubLeagues: Bool { true }
}

extension GameState {

    /// Opens a player's profile as its own screen, remembering where the
    /// manager came from so Done takes him back there (it used to drop him
    /// on the squad screen whatever he was doing).
    public func openProfile(_ playerId: UUID) {
        if case .playerDetail = currentScreen {} else { screenBeforeProfile = currentScreen }
        currentScreen = .playerDetail(playerId)
    }

    /// Leaves a profile opened with `openProfile`.
    public func closeProfile() {
        currentScreen = screenBeforeProfile ?? .squad
        screenBeforeProfile = nil
    }

    /// The league round a fixture belongs to (1 for the opening round).
    /// A fixture's `matchWeek` is its calendar slot, which counts cup nights
    /// too, so it is not the round number.
    public func leagueRound(of fixture: Fixture) -> Int {
        let slots = Set(season.fixtures.lazy
            .filter { $0.competition == fixture.competition && $0.cupRound == nil }
            .map(\.matchWeek)).sorted()
        return (slots.firstIndex(of: fixture.matchWeek) ?? 0) + 1
    }

    /// The league round a division is on now.
    public func currentLeagueRound(competition: String) -> Int {
        let slots = Set(season.fixtures.lazy
            .filter { $0.competition == competition && $0.cupRound == nil }
            .map(\.matchWeek))
        guard !slots.isEmpty else { return 1 }
        return min(slots.count, slots.filter { $0 < season.currentWeek }.count + 1)
    }

    /// Takes the leagues of countries no longer in the game (Australia,
    /// Asia, Africa and South America) out of an older save, between
    /// seasons. A league is left alone if the user's own club is in it.
    /// Players on loan at the departing clubs go back to their own clubs.
    func pruneLeaguesOutsideTheGame() {
        let removedTiers = Set(leagues.map(\.tier).filter { !$0.country.hasClubLeagues })
            .filter { tier in userClub?.leagueTier != tier }
        guard !removedTiers.isEmpty else { return }
        let removedClubIds = Set(clubs.filter { removedTiers.contains($0.leagueTier) }.map(\.id))

        // Loanees go home first.
        var returning: [(parentIdx: Int, player: Player)] = []
        for club in clubs where removedClubIds.contains(club.id) {
            for player in club.players {
                guard let loan = player.loan, !removedClubIds.contains(loan.parentClubId),
                      let parentIdx = clubs.firstIndex(where: { $0.id == loan.parentClubId }) else { continue }
                var back = player
                back.loan = nil
                returning.append((parentIdx, back))
            }
        }
        for item in returning { clubs[item.parentIdx].addPlayer(item.player) }

        clubs.removeAll { removedClubIds.contains($0.id) }
        leagues.removeAll { removedTiers.contains($0.tier) }
        rivalries.removeAll { removedClubIds.contains($0.clubA) || removedClubIds.contains($0.clubB) }
        pendingTransferOffers.removeAll { removedClubIds.contains($0.fromClubId) || removedClubIds.contains($0.toClubId) }
        jobOffers.removeAll { offer in offer.clubId.map { removedClubIds.contains($0) } ?? false }
        transferInstallments.removeAll { removedClubIds.contains($0.payerClubId) || removedClubIds.contains($0.payeeClubId) }
        for idx in clubs.indices {
            clubs[idx].ensureTacticalIntegrity()
            clubs[idx].finances.currentWageBill = clubs[idx].totalWeeklyWageBill
        }
    }
}
