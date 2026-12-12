//
//  PreseasonTableView.swift
//  Touchline
//
//  The Pre-Season tab of the Standings screen: the invitational cup's full
//  league table (P W D L GF GA GD Pts and form), its results, the winners
//  with their trophy, and every friendly, tour match and home trophy game.
//

import SwiftUI

struct PreseasonSections: View {
    @Environment(GameState.self) private var gameState

    /// Pre-season fixtures for the season, oldest first.
    private var fixtures: [Fixture] {
        gameState.season.fixtures
            .filter { GameState.isPreseason($0.competition) }
            .sorted { $0.date < $1.date }
    }

    var body: some View {
        let fixtures = self.fixtures
        let cups = Array(Set(fixtures.map(\.competition).filter { $0.hasPrefix(GameState.preseasonCupPrefix) })).sorted()
        let others = fixtures.filter { !$0.competition.hasPrefix(GameState.preseasonCupPrefix) }

        if fixtures.isEmpty {
            Section {
                Text("No pre-season matches this summer.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        ForEach(cups, id: \.self) { cup in
            cupSections(cup, games: fixtures.filter { $0.competition == cup })
        }
        if !others.isEmpty {
            Section(header: Text("Friendlies and Tour")) {
                ForEach(others) { fixture in
                    matchRow(fixture, showCompetition: true)
                }
            }
        }
    }

    // MARK: Invitational cup

    @ViewBuilder
    private func cupSections(_ competition: String, games: [Fixture]) -> some View {
        let title = GameState.preseasonTitle(competition)
        let table = gameState.preseasonCupTable(competition)
        let finished = games.allSatisfy(\.isPlayed)

        if finished, let first = table.first, let champion = gameState.club(withId: first.clubId) {
            Section {
                HStack(spacing: 12) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(LinearGradient(colors: [Color(hex: "FFF2B0"), Color.goldAccent, Color(hex: "C8961E")],
                                                        startPoint: .top, endPoint: .bottom))
                        .accessibilityHidden(true)
                    CrestView(club: champion, size: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(champion.name) lift the \(title)")
                            .font(.headline)
                        Text("\(first.points) points from \(first.played) games")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
            }
        }

        Section(header: tableHeader(title)) {
            ForEach(Array(table.enumerated()), id: \.element.id) { index, row in
                tableRow(rank: index + 1, row: row, champion: finished && index == 0)
            }
        }

        Section(header: Text("\(title) results")) {
            ForEach(games) { game in
                matchRow(game, showCompetition: false)
            }
        }
    }

    private func tableHeader(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
            HStack(spacing: 4) {
                Color.clear.frame(width: 4, height: 1)
                Text("#").frame(width: 18, alignment: .leading)
                Text("Club")
                Spacer()
                ForEach(["P", "W", "D", "L", "GF", "GA"], id: \.self) { Text($0).frame(width: 22, alignment: .trailing) }
                Text("GD").frame(width: 28, alignment: .trailing)
                Text("Pts").frame(width: 28, alignment: .trailing)
            }
            .font(.caption)
            .fontWeight(.bold)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
        }
    }

    private func tableRow(rank: Int, row: LeagueStanding, champion: Bool) -> some View {
        let club = gameState.club(withId: row.clubId)
        let isUser = row.clubId == gameState.userClubId
        let gd = row.goalDifference > 0 ? "+\(row.goalDifference)" : "\(row.goalDifference)"
        return HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2)
                .fill(champion ? Color.goldAccent : Color.clear)
                .frame(width: 4, height: 30)
            Text("\(rank)")
                .font(.caption.monospacedDigit())
                .frame(width: 18, alignment: .leading)
            if let club { CrestView(club: club, size: 20) }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(club?.name ?? "Club")
                        .font(.subheadline)
                        .fontWeight(isUser ? .bold : .regular)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    if champion {
                        Image(systemName: "trophy.fill")
                            .font(.caption)
                            .foregroundStyle(Color.goldAccent)
                    }
                }
                HStack(spacing: 3) {
                    ForEach(Array(row.form.enumerated()), id: \.offset) { _, letter in
                        Text(letter)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 14, height: 14)
                            .background(letter == "W" ? Color.winGreen : letter == "D" ? Color.drawGray : Color.lossRed)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                }
            }
            Spacer(minLength: 2)
            Group {
                Text("\(row.played)").frame(width: 22, alignment: .trailing)
                Text("\(row.won)").frame(width: 22, alignment: .trailing)
                Text("\(row.drawn)").frame(width: 22, alignment: .trailing)
                Text("\(row.lost)").frame(width: 22, alignment: .trailing)
                Text("\(row.goalsFor)").frame(width: 22, alignment: .trailing)
                Text("\(row.goalsAgainst)").frame(width: 22, alignment: .trailing)
                Text(gd).frame(width: 28, alignment: .trailing)
            }
            .font(.caption.monospacedDigit())
            Text("\(row.points)")
                .font(.subheadline.monospacedDigit())
                .fontWeight(.bold)
                .frame(width: 28, alignment: .trailing)
        }
        .padding(.vertical, 2)
        .listRowBackground(isUser ? Color.accentColor.opacity(0.12) : nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(rowLabel(rank: rank, name: club?.name ?? "Club", row: row, champion: champion))
    }

    private func rowLabel(rank: Int, name: String, row: LeagueStanding, champion: Bool) -> String {
        var text = AccessibilityFormatter.standingRow(rank: rank, clubName: name, standing: row)
        text += " Goals for \(row.goalsFor), against \(row.goalsAgainst)."
        if !row.form.isEmpty { text += " Form: \(row.form.joined(separator: " "))." }
        if champion { text += " Winners, trophy." }
        return text
    }

    // MARK: Matches

    private func matchRow(_ fixture: Fixture, showCompetition: Bool) -> some View {
        let home = gameState.clubName(for: fixture.homeClubId)
        let away = gameState.clubName(for: fixture.awayClubId)
        let involvesUser = gameState.userClubId.map { fixture.involves(clubId: $0) } ?? false
        let winner = fixture.result?.winnerClubId
        let score = fixture.result.map { "\($0.playedHomeGoals) - \($0.playedAwayGoals)" } ?? "v"
        let isTrophy = fixture.competition.hasPrefix("Pre-Season Trophy: ")
        return VStack(spacing: 4) {
            if showCompetition {
                HStack(spacing: 4) {
                    if isTrophy {
                        Image(systemName: "trophy.fill").foregroundStyle(Color.goldAccent).accessibilityHidden(true)
                    }
                    Text("\(dayMonth(fixture.date)) · \(GameState.preseasonTitle(fixture.competition))")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            } else {
                Text(dayMonth(fixture.date))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 6) {
                Text(home)
                    .fontWeight(winner == fixture.homeClubId ? .bold : .regular)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Text(score)
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .frame(width: 52)
                Text(away)
                    .fontWeight(winner == fixture.awayClubId ? .bold : .regular)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.subheadline)
        }
        .listRowBackground(involvesUser ? Color.accentColor.opacity(0.12) : nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(matchLabel(fixture, home: home, away: away, showCompetition: showCompetition, isTrophy: isTrophy))
    }

    private func matchLabel(_ fixture: Fixture, home: String, away: String, showCompetition: Bool, isTrophy: Bool) -> String {
        let prefix = "\(dayMonth(fixture.date))" + (showCompetition ? ", \(GameState.preseasonTitle(fixture.competition))" : "") + ". "
        guard let result = fixture.result else { return prefix + "\(home) versus \(away), to be played." }
        var text = prefix + "\(home) \(result.playedHomeGoals), \(away) \(result.playedAwayGoals)."
        if isTrophy, let winner = result.winnerClubId {
            text += " \(gameState.clubName(for: winner)) win the trophy."
        }
        return text
    }

    /// "2026-08-04" as "4 Aug".
    private func dayMonth(_ date: String) -> String {
        let parts = date.split(separator: "-")
        guard parts.count == 3, let month = Int(parts[1]), let day = Int(parts[2]), (1...12).contains(month) else { return date }
        let names = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        return "\(day) \(names[month - 1])"
    }
}
