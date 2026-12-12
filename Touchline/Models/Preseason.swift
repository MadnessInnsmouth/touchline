//
//  Preseason.swift
//  Touchline
//
//  A pre-season like the real thing, sized to the club. Everyone plays a
//  friendly at a small local club. Big clubs go on a summer tour abroad
//  against other big names for large appearance fees, and host their own
//  home trophy match. Everyone else plays an invitational cup: four clubs,
//  two games each, a full league table, a trophy and prize money.
//

import Foundation

extension GameState {

    static let preseasonFriendly = "Pre-Season Friendly"
    static let preseasonTourPrefix = "Pre-Season Tour: "
    static let preseasonCupPrefix = "Pre-Season Cup: "
    static let preseasonTrophySuffix = " Trophy"

    /// Whether a competition name is a pre-season match of any kind.
    static func isPreseason(_ competition: String) -> Bool {
        competition == preseasonFriendly || competition.hasPrefix(preseasonTourPrefix)
            || competition.hasPrefix(preseasonCupPrefix) || competition.hasPrefix("Pre-Season Trophy: ")
    }

    /// Builds the summer programme for the manager's club.
    func schedulePreseason(year: Int) {
        guard gameMode == .manageClub, let user = userClub else { return }
        let others = clubs.filter { !$0.isUserClub }
        guard others.count >= 6 else { return }
        let country = user.leagueTier.country
        let big = user.reputation >= 78
        var used: Set<UUID> = [user.id]
        func date(_ day: Int) -> String { String(format: "%d-08-%02d", year, day) }
        func pick(_ pool: [Club]) -> Club? {
            guard let c = pool.first(where: { !used.contains($0.id) }) else { return nil }
            used.insert(c.id)
            return c
        }
        var lines: [String] = []

        // 1. A friendly at a small local club.
        let local = others.filter { $0.leagueTier.country == country && $0.reputation < user.reputation - 10 }
            .sorted { $0.reputation > $1.reputation }
        if let host = pick(local) ?? pick(others.sorted { $0.reputation < $1.reputation }) {
            season.fixtures.append(Fixture(homeClubId: host.id, awayClubId: user.id, matchWeek: 0,
                                           date: date(1), competition: Self.preseasonFriendly))
            lines.append("1 August: away at \(host.name), a friendly at their ground.")
        }

        if big {
            // 2. A summer tour abroad against other big names.
            let tour = ["USA Tour", "Asia Tour", "Australia Tour", "Middle East Tour"][abs(user.name.hashValueStable &+ year) % 4]
            let rivals = others.filter { $0.leagueTier.country != country && $0.reputation >= 72 }
                .sorted { abs($0.reputation - user.reputation) < abs($1.reputation - user.reputation) }
            for day in [3, 5] {
                guard let opponent = pick(rivals) else { break }
                season.fixtures.append(Fixture(homeClubId: user.id, awayClubId: opponent.id, matchWeek: 0,
                                               date: date(day), competition: Self.preseasonTourPrefix + tour))
                lines.append("\(day) August: \(opponent.name) on the \(tour).")
            }
            // 3. The club's own home trophy against a famous guest.
            if let guest = pick(rivals) {
                season.fixtures.append(Fixture(homeClubId: user.id, awayClubId: guest.id, matchWeek: 0,
                                               date: date(7), competition: "Pre-Season Trophy: \(user.name)\(Self.preseasonTrophySuffix)"))
                lines.append("7 August: the \(user.name) Trophy at home to \(guest.name).")
            }
        } else {
            // 2. An invitational cup: four clubs, two games each.
            let names = ["Summer Invitational", "Coastal Cup", "Alpine Cup", "Lakeside Trophy", "Capital Invitational"]
            let cupName = Self.preseasonCupPrefix + names[abs(user.name.hashValueStable &+ year) % names.count]
            let similar = others.sorted { abs($0.reputation - user.reputation) < abs($1.reputation - user.reputation) }
            if let a = pick(similar), let b = pick(similar), let c = pick(similar) {
                season.fixtures.append(Fixture(homeClubId: user.id, awayClubId: a.id, matchWeek: 0, date: date(4), competition: cupName))
                season.fixtures.append(Fixture(homeClubId: b.id, awayClubId: c.id, matchWeek: 0, date: date(4), competition: cupName))
                season.fixtures.append(Fixture(homeClubId: user.id, awayClubId: b.id, matchWeek: 0, date: date(6), competition: cupName))
                season.fixtures.append(Fixture(homeClubId: a.id, awayClubId: c.id, matchWeek: 0, date: date(6), competition: cupName))
                lines.append("4 and 6 August: the \(cupName.dropFirst(Self.preseasonCupPrefix.count)) with \(a.name), \(b.name) and \(c.name). The winners take the prize money.")
            }
        }

        addNews(headline: "Pre-Season Schedule Set",
                body: lines.joined(separator: " ") + " Appearance fees and prize money go straight into the club's accounts.",
                category: .general, sender: "First-Team Coach")
    }

    /// Money for a pre-season match the manager's club has just played.
    func payPreseasonMoney(_ fixture: Fixture) {
        guard Self.isPreseason(fixture.competition), let uid = userClubId,
              let idx = clubs.firstIndex(where: { $0.id == uid }), let result = fixture.result else { return }
        let rep = Double(clubs[idx].reputation)
        let scale = max(0.05, pow(rep / 80, 3))
        var fee: Int
        if fixture.competition.hasPrefix(Self.preseasonTourPrefix) {
            fee = Int(4_000_000 * scale)
        } else if fixture.competition.hasPrefix("Pre-Season Trophy: ") {
            fee = Int(2_500_000 * scale)
            let title = Self.preseasonTitle(fixture.competition)
            let opponent = fixture.homeClubId == uid ? fixture.awayClubId : fixture.homeClubId
            if result.outcomeLetter(for: uid) == "W" {
                lines(news: "\(clubs[idx].name) Win Their Own Trophy",
                      body: "The \(title) stays at home after a win in front of a full house.")
                awardPreseasonTrophy(title, to: uid, runnerUpId: opponent, subtitle: result.scoreLine)
            } else if let winner = result.winnerClubId {
                awardPreseasonTrophy(title, to: winner, runnerUpId: uid, subtitle: result.scoreLine)
            }
        } else if fixture.competition.hasPrefix(Self.preseasonCupPrefix) {
            fee = Int(400_000 * scale)
        } else {
            fee = Int(60_000 * scale)
        }
        fee = max(fee, 10_000)
        clubs[idx].finances.balance += fee
        seasonLedger?.commercial += fee
        settlePreseasonCup(fixture.competition)
    }

    /// The invitational's full table: P W D L GF GA GD Pts and form, sorted
    /// by points, then goal difference, then goals scored, then name.
    func preseasonCupTable(_ competition: String) -> [LeagueStanding] {
        let games = season.fixtures.filter { $0.competition == competition }
        var rows: [UUID: LeagueStanding] = [:]
        for g in games {
            if rows[g.homeClubId] == nil { rows[g.homeClubId] = LeagueStanding(clubId: g.homeClubId) }
            if rows[g.awayClubId] == nil { rows[g.awayClubId] = LeagueStanding(clubId: g.awayClubId) }
        }
        for g in games.sorted(by: { $0.date < $1.date }) {
            guard let r = g.result else { continue }
            let h = r.playedHomeGoals, a = r.playedAwayGoals
            for (id, gf, ga) in [(g.homeClubId, h, a), (g.awayClubId, a, h)] {
                guard var row = rows[id] else { continue }
                row.played += 1
                row.goalsFor += gf
                row.goalsAgainst += ga
                row.goalDifference = row.goalsFor - row.goalsAgainst
                if gf > ga {
                    row.won += 1; row.points += 3; row.form.append("W")
                } else if gf == ga {
                    row.drawn += 1; row.points += 1; row.form.append("D")
                } else {
                    row.lost += 1; row.form.append("L")
                }
                rows[id] = row
            }
        }
        return rows.values.sorted {
            if $0.points != $1.points { return $0.points > $1.points }
            if $0.goalDifference != $1.goalDifference { return $0.goalDifference > $1.goalDifference }
            if $0.goalsFor != $1.goalsFor { return $0.goalsFor > $1.goalsFor }
            return clubName(for: $0.clubId) < clubName(for: $1.clubId)
        }
    }

    /// The display name of a pre-season competition: "Coastal Cup",
    /// "Arsenal Trophy", "USA Tour".
    static func preseasonTitle(_ competition: String) -> String {
        for prefix in [preseasonCupPrefix, preseasonTourPrefix, "Pre-Season Trophy: "] where competition.hasPrefix(prefix) {
            return String(competition.dropFirst(prefix.count))
        }
        return competition
    }

    /// Puts a pre-season trophy in the record books and the trophy cabinet.
    /// The manager's own wins get a celebration screen.
    func awardPreseasonTrophy(_ title: String, to winnerId: UUID, runnerUpId: UUID?, subtitle: String) {
        let year = season.year
        guard !history.honours.contains(where: { $0.kind == .preseason && $0.season == year && $0.competition == title }) else { return }
        history.honours.append(HonourRecord(season: year, competition: title, kind: .preseason,
                                            clubId: winnerId, clubName: clubName(for: winnerId),
                                            runnerUpName: runnerUpId.map { clubName(for: $0) }))
        if winnerId == userClubId {
            celebrate(.cup, clubId: winnerId, title: "PRE-SEASON WINNERS!", subtitle: "\(title) \(year) · \(subtitle)")
        }
    }

    /// When every game of an invitational cup is played: the final table,
    /// the trophy for the winners, and prize money for the manager's club.
    func settlePreseasonCup(_ competition: String) {
        guard competition.hasPrefix(Self.preseasonCupPrefix), let uid = userClubId,
              let idx = clubs.firstIndex(where: { $0.id == uid }) else { return }
        let games = season.fixtures.filter { $0.competition == competition }
        guard !games.isEmpty, games.allSatisfy(\.isPlayed) else { return }
        let cup = Self.preseasonTitle(competition)
        let year = season.year
        // Settled once only. Saves from 4.3 settled with a news item and no record.
        guard !history.honours.contains(where: { $0.kind == .preseason && $0.season == year && $0.competition == cup }),
              !news.contains(where: { $0.headline.hasPrefix(cup) && $0.date.hasPrefix(String(season.currentDate.prefix(4))) })
        else { return }
        let table = preseasonCupTable(competition)
        guard let winner = table.first, let place = table.firstIndex(where: { $0.clubId == uid }) else { return }
        awardPreseasonTrophy(cup, to: winner.clubId, runnerUpId: table.count > 1 ? table[1].clubId : nil,
                             subtitle: "\(winner.points) pts from \(winner.played) games")
        let scale = max(0.05, pow(Double(clubs[idx].reputation) / 80, 3))
        let prize = max(place == 0 ? Int(1_500_000 * scale) : place == 1 ? Int(600_000 * scale) : Int(250_000 * scale), 10_000)
        clubs[idx].finances.balance += prize
        seasonLedger?.commercial += prize
        let standings = table.enumerated().map {
            "\($0.offset + 1). \(clubName(for: $0.element.clubId)) \($0.element.points) pts, goal difference \($0.element.goalDifference)"
        }.joined(separator: "; ")
        let ordinal = place == 1 ? "2nd" : place == 2 ? "3rd" : "\(place + 1)th"
        if place == 0 {
            lines(news: "\(cup) Winners!",
                  body: "\(clubs[idx].name) win the \(cup), lift the trophy and take \(Player.formatCurrency(prize)) in prize money. Final table: \(standings).")
        } else {
            lines(news: "\(cup): \(ordinal) Place",
                  body: "\(clubName(for: winner.clubId)) lift the trophy. \(clubs[idx].name) finish \(ordinal) and take \(Player.formatCurrency(prize)). Final table: \(standings).")
        }
    }

    /// Daily in August: settles any invitational whose last game was
    /// between the other clubs.
    func settlePendingPreseasonCups() {
        guard currentMonth == 8 else { return }
        let cups = Set(season.fixtures.lazy.filter { $0.matchWeek == 0 && $0.competition.hasPrefix(Self.preseasonCupPrefix) }.map(\.competition))
        for cup in cups { settlePreseasonCup(cup) }
    }

    private func lines(news headline: String, body: String) {
        addNews(headline: headline, body: body, category: .general, sender: NewsItem.newsDesk)
    }
}
