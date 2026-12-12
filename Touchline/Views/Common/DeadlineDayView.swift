//
//  DeadlineDayView.swift
//  Touchline
//
//  Transfer deadline day, hour by hour: a clock counting down to the 11pm
//  deadline and a ticker of the late deals, with bids for your players
//  landing in your inbox as they come.
//

import SwiftUI

struct DeadlineDayView: View {
    @Environment(GameState.self) private var gameState
    var onClose: () -> Void = {}
    @State private var hour = GameState.deadlineDayFirstHour
    @State private var ticker: [String] = []

    private var done: Bool { hour > GameState.deadlineDayLastHour }
    private var hoursLeft: Int { max(0, GameState.deadlineDayLastHour - hour + 1) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    Text("TRANSFER DEADLINE DAY")
                        .font(.caption.weight(.heavy))
                        .tracking(2)
                        .foregroundStyle(Color.lossRed)
                    Text(done ? "23:00" : String(format: "%02d:00", hour))
                        .font(.system(size: 56, weight: .black, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                    Text(done ? "The window is shut." : hoursLeft == 1 ? "One hour to the deadline!" : "\(hoursLeft) hours to the deadline")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .gfCard()
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)

                Text("Clubs pay over the odds for late deals, and bids for your players can land at any hour. Make your own signings too: clubs answer your bids within the hour today.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if gameState.gameMode == .createClub {
                    if let req = gameState.pendingManagerRequest {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Manager Sign-Off: \(req.playerName) (\(req.position), \(req.rating))")
                                .font(.subheadline.weight(.semibold))
                            Text("From \(req.sellerName) · Fee \(Player.formatCurrency(req.fee)) · Wage \(Player.formatCurrency(req.wage))/w")
                                .font(.caption).foregroundStyle(.secondary)
                            HStack(spacing: 8) {
                                Button("Approve") {
                                    let msg = gameState.approveManagerRequest()
                                    ticker.insert(msg, at: 0)
                                }
                                .buttonStyle(.gfSolid)
                                Button("Decline") {
                                    gameState.declineManagerRequest()
                                    ticker.insert("Turned down \(req.playerName).", at: 0)
                                }
                                .buttonStyle(.gfDanger)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .gfCard()
                    }
                    ForEach(gameState.ownerLiveIncomingBids) { offer in
                        let playerName = gameState.userClub?.players.first(where: { $0.id == offer.playerId })?.fullName ?? "Player"
                        let bidderName = gameState.club(withId: offer.toClubId)?.name ?? "Another club"
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Bid for \(playerName): \(Player.formatCurrency(offer.fee))")
                                .font(.subheadline.weight(.semibold))
                            Text("From \(bidderName)")
                                .font(.caption).foregroundStyle(.secondary)
                            HStack(spacing: 8) {
                                Button("Accept") {
                                    gameState.acceptIncomingOffer(offerId: offer.id)
                                    ticker.insert("Accepted \(Player.formatCurrency(offer.fee)) for \(playerName).", at: 0)
                                }
                                .buttonStyle(.gfSolid)
                                Button("Reject") {
                                    gameState.rejectIncomingOffer(offerId: offer.id)
                                    ticker.insert("Rejected bid for \(playerName).", at: 0)
                                }
                                .buttonStyle(.gfOutline)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .gfCard()
                    }
                }

                if gameState.gameMode == .manageClub && !done {
                    // Do your own business before 11pm; clubs answer within the hour.
                    NavigationLink {
                        TransferHubView()
                            .navigationTitle("Transfers")
                    } label: {
                        Text("Make a Signing")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.gfSolid)
                    .accessibilityHint("Opens the transfer market. Clubs answer your bids within the hour today.")
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        if ticker.isEmpty {
                            Text("Quiet so far. The phones will start ringing soon.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        ForEach(Array(ticker.enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(.subheadline.weight(line.contains("DONE DEAL") || line.contains("bid") ? .semibold : .regular))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(12)
                }
                .gfCard()

                if done {
                    Button("Back to the Club") {
                        try? SaveManager.shared.autoSave(gameState: gameState)
                        onClose()
                    }
                    .buttonStyle(.gfPrimary)
                } else {
                    Button("Advance One Hour") { play(hours: 1) }
                        .buttonStyle(.gfPrimary)
                    Button("Skip to the Deadline") { play(hours: hoursLeft) }
                        .buttonStyle(.gfOutline)
                }
            }
            .padding()
            .stadiumBackground()
            .navigationTitle("Deadline Day")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    /// Plays `hours` hours of the day and adds what happened to the ticker.
    private func play(hours: Int) {
        var fresh: [String] = []
        for _ in 0..<hours where hour <= GameState.deadlineDayLastHour {
            fresh += gameState.playDeadlineDayHour(hour)
            hour += 1
        }
        withAnimation { ticker.insert(contentsOf: fresh.reversed(), at: 0) }
        let spoken = fresh.isEmpty ? "No deals this hour." : fresh.joined(separator: " ")
        UIAccessibility.post(notification: .announcement, argument: spoken)
        try? SaveManager.shared.autoSave(gameState: gameState)
    }
}
