//
//  TrophyCabinetView.swift
//  Touchline
//
//  The club's trophy cabinet: every trophy won while you've been playing,
//  on gold-lit shelves, grouped by competition with the seasons each was won.
//

import SwiftUI

struct TrophyCabinetView: View {
    @Environment(GameState.self) private var gameState

    /// One shelf: a competition and the seasons it was won.
    struct Shelf: Identifiable {
        var id: String { competition }
        let competition: String
        let kind: HonourRecord.Kind
        var seasons: [String]
    }

    private static let gold = Color(hex: "FFD45C")

    private var club: Club? { gameState.userClub }

    /// Trophies from the record books, plus any cup already won this season.
    private var shelves: [Shelf] {
        guard let club else { return [] }
        var byCompetition: [String: Shelf] = [:]
        for honour in gameState.history.honours(for: club.id) {
            byCompetition[honour.competition, default: Shelf(competition: honour.competition, kind: honour.kind, seasons: [])]
                .seasons.append(honour.season)
        }
        let year = gameState.season.year
        for cup in gameState.domesticCups where cup.championClubId == club.id {
            var shelf = byCompetition[cup.name, default: Shelf(competition: cup.name, kind: .cup, seasons: [])]
            if !shelf.seasons.contains(year) { shelf.seasons.insert(year, at: 0) }
            byCompetition[cup.name] = shelf
        }
        let order: [HonourRecord.Kind: Int] = [.europe: 0, .league: 1, .cup: 2, .preseason: 3]
        return byCompetition.values.sorted {
            if $0.kind != $1.kind { return (order[$0.kind] ?? 3) < (order[$1.kind] ?? 3) }
            if $0.seasons.count != $1.seasons.count { return $0.seasons.count > $1.seasons.count }
            return $0.competition < $1.competition
        }
    }

    private func symbol(for kind: HonourRecord.Kind) -> String {
        switch kind {
        case .europe: return "star.circle.fill"
        case .preseason: return "trophy"
        case .league: return "trophy.fill"
        case .cup: return "trophy.circle.fill"
        }
    }

    var body: some View {
        let shelves = self.shelves
        let total = shelves.reduce(0) { $0 + $1.seasons.count }
        ScrollView {
            VStack(spacing: 16) {
                if let club {
                    VStack(spacing: 8) {
                        CrestView(club: club, size: 64)
                        Text(club.name.uppercased())
                            .font(.gfDisplay(22))
                            .multilineTextAlignment(.center)
                        Text(total == 0 ? "No trophies yet" : total == 1 ? "1 trophy" : "\(total) trophies")
                            .font(.headline)
                            .foregroundStyle(Self.gold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(LinearGradient(colors: [Color(hex: club.primaryColor).opacity(0.8), Color.black.opacity(0.6)],
                                                 startPoint: .top, endPoint: .bottom))
                    )
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                }

                if shelves.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "trophy")
                            .font(.system(size: 54))
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                        Text("The cabinet is empty, for now.")
                            .font(.headline)
                        Text("Every league title, cup, European trophy and pre-season trophy you win here will be put on display.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(30)
                    .frame(maxWidth: .infinity)
                    .gfCard()
                } else {
                    ForEach(shelves) { shelf in
                        shelfView(shelf)
                    }
                }
            }
            .padding()
        }
        .stadiumBackground()
        .navigationTitle("Trophy Cabinet")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// A glass shelf: one trophy per win, the competition and the seasons.
    private func shelfView(_ shelf: Shelf) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text((shelf.kind == .preseason ? "\(shelf.competition) · Pre-Season" : shelf.competition).uppercased())
                    .font(.gfLabel(15))
                Spacer()
                Text("× \(shelf.seasons.count)")
                    .font(.title3.weight(.black))
                    .foregroundStyle(Self.gold)
            }
            // The trophies themselves, side by side on the shelf.
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 14) {
                    ForEach(Array(shelf.seasons.enumerated()), id: \.offset) { _, season in
                        VStack(spacing: 4) {
                            Image(systemName: symbol(for: shelf.kind))
                                .font(.system(size: shelf.kind == .preseason ? 28 : shelf.kind == .cup ? 34 : 40))
                                .foregroundStyle(
                                    LinearGradient(colors: [Color(hex: "FFF2B0"), Self.gold, Color(hex: "C8961E")],
                                                   startPoint: .top, endPoint: .bottom)
                                )
                                .shadow(color: Self.gold.opacity(0.6), radius: 8)
                            Text(season)
                                .font(.caption2.weight(.bold).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 6)
            }
            // The shelf itself.
            RoundedRectangle(cornerRadius: 2)
                .fill(LinearGradient(colors: [Self.gold.opacity(0.7), Self.gold.opacity(0.2)],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(height: 4)
        }
        .padding(14)
        .gfCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(shelf.competition)\(shelf.kind == .preseason ? ", pre-season" : ""): \(shelf.seasons.count) \(shelf.seasons.count == 1 ? "win" : "wins"), in \(shelf.seasons.joined(separator: ", ")).")
    }
}
