//
//  CalendarSimView.swift
//  Touchline
//
//  The Calendar, from Home: your next fixtures, and simulate ahead as far as
//  you like (the next match, a few matches, a date, the end of the season or
//  several seasons). Your matches get instant results; it stops for anything
//  that needs you. The screen stays live while it runs, and Stop works at
//  any moment.
//

import SwiftUI

struct CalendarSimView: View {
    @Environment(GameState.self) private var gameState

    @State private var running = false
    @State private var stopFlag: SimStopFlag?
    @State private var simDate: String?
    @State private var ticker: [String] = []
    @State private var status: String?
    // Off by default: a sim runs straight through unless you ask it to stop.
    @State private var stopForMail = false
    @State private var stopOnDeadline = false
    @State private var seasons = 2
    @State private var targetDate = Date()

    private static let parser: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    private var today: Date { Self.parser.date(from: gameState.season.currentDate) ?? Date() }

    private var upcoming: [Fixture] {
        guard let uid = gameState.userClubId else { return [] }
        return Array(gameState.season.upcomingFixtures(forClub: uid).prefix(5))
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    // While simulating, the date the background copy has reached.
                    Text(DashboardView.longDate(running ? (simDate ?? gameState.season.currentDate) : gameState.season.currentDate))
                        .font(.title3.weight(.bold))
                    if running {
                        Text("Simulating…").font(.subheadline).foregroundStyle(.secondary)
                    } else if let status {
                        Text(status).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                if running {
                    HStack {
                        ProgressView()
                        Spacer()
                        Button("Stop", role: .destructive) { stopFlag?.set() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }

            if !running {
                Section(header: Text("Coming up")) {
                    if upcoming.isEmpty {
                        Text("No more fixtures this season.").foregroundStyle(.secondary)
                    }
                    ForEach(upcoming) { fixture in
                        if let uid = gameState.userClubId {
                            FixtureCardRow(fixture: fixture, userClubId: uid,
                                           derbyName: gameState.derbyName(for: fixture))
                        }
                    }
                }

                Section(header: Text("Simulate"),
                        footer: Text("Your matches get an instant result; every other match plays as normal.")) {
                    Button("To the Next Match") { run(.matches(1)) }
                    Button("The Next 5 Matches") { run(.matches(5)) }
                    Button("To the End of the Season") { run(.endOfSeason) }
                    DatePicker("To a date", selection: $targetDate,
                               in: today...today.addingTimeInterval(400 * 86_400), displayedComponents: .date)
                    Button("Simulate to \(targetDate.formatted(date: .abbreviated, time: .omitted))") {
                        run(.date(Self.parser.string(from: targetDate)))
                    }
                    Stepper("\(seasons) seasons", value: $seasons, in: 1...20)
                    Button("Simulate \(seasons) \(seasons == 1 ? "Season" : "Seasons")") { run(.seasons(seasons)) }
                }

                Section(header: Text("Stop for")) {
                    Toggle("Bids, the board, contracts and injuries", isOn: $stopForMail)
                    if gameState.gameMode == .manageClub {
                        Toggle("Transfer deadline day", isOn: $stopOnDeadline)
                    }
                }
            }

            if !ticker.isEmpty {
                Section(header: Text("Results")) {
                    ForEach(Array(ticker.prefix(60).enumerated()), id: \.offset) { _, line in
                        Text(line).font(.subheadline)
                    }
                }
            }
        }
        .stadiumBackground()
        .navigationTitle("Calendar")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { targetDate = today }
        .onDisappear { stopFlag?.set() }
    }


    /// Runs the whole simulation on a background copy of the game, so the
    /// screen (and VoiceOver) never freezes. The copy replaces the live game
    /// when it finishes or Stop is tapped.
    private func run(_ target: GameState.SimTarget) {
        guard !running else { return }
        running = true
        status = nil
        ticker = []
        simDate = nil
        gameState.isSimulatingAhead = true
        let work = gameState.makeSnapshot()
        work.savesDisabled = true
        let flag = SimStopFlag()
        stopFlag = flag
        let mail = stopForMail, deadline = stopOnDeadline
        Task {
            let outcome = await Task.detached(priority: .userInitiated) {
                CalendarSimView.simulate(work, target: target, stopForMail: mail, stopOnDeadline: deadline, flag: flag,
                                         progress: { date in Task { @MainActor in simDate = date } }) { line in
                    Task { @MainActor in
                        ticker.insert(line, at: 0)
                        if ticker.count > 60 { ticker.removeLast(ticker.count - 60) }
                    }
                }
            }.value
            work.savesDisabled = false
            gameState.replaceContents(with: work)
            gameState.isSimulatingAhead = false
            try? SaveManager.shared.autoSave(gameState: gameState)
            running = false
            let message: String
            switch outcome.stop {
            case .done: message = outcome.played > 0 ? "Done: \(outcome.played) \(outcome.played == 1 ? "match" : "matches") played." : "Done."
            case .stopped: message = "Stopped."
            case .reachedDate(let d): message = "Reached \(DashboardView.longDate(d))."
            case .seasonOver: message = "The season is over. Your season review is waiting on Home."
            case .sacked: message = "You've been sacked."
            case .deadlineDay: message = "It's transfer deadline day. Play it from Home."
            case .mail(let headline): message = "Stopped for: \(headline). Check your inbox."
            }
            status = message
            UIAccessibility.post(notification: .announcement, argument: message)
        }
    }

    enum SimEnd { case done, stopped, reachedDate(String), seasonOver, sacked, deadlineDay, mail(String) }

    /// The simulation loop. Runs off the main thread on a private copy.
    nonisolated static func simulate(_ game: GameState, target: GameState.SimTarget, stopForMail: Bool,
                                     stopOnDeadline: Bool, flag: SimStopFlag,
                                     progress: @escaping (String) -> Void,
                                     report: @escaping (String) -> Void) -> (stop: SimEnd, played: Int) {
        var seen = Set(game.news.map(\.id))
        var lastDate = ""
        var lastSent = Date.distantPast
        var played = 0
        var seasonsDone = 0
        var steps = 0
        while steps < 20_000 {
            if flag.isSet { return (.stopped, played) }
            // The date for the header, at most four times a second.
            let today = game.season.currentDate
            if today != lastDate, Date().timeIntervalSince(lastSent) > 0.25 {
                lastDate = today
                lastSent = Date()
                progress(today)
            }
            if case .date(let d) = target, game.season.currentDate >= d { return (.reachedDate(d), played) }
            if game.isEndOfSeason {
                if case .seasons(let n) = target, seasonsDone + 1 < n {
                    seasonsDone += 1
                    game.startNewSeason()
                    report("A new season begins: \(game.season.year).")
                    continue
                }
                return (.seasonOver, played)
            }
            if game.gameMode == .manageClub && game.isUnemployed { return (.sacked, played) }
            if game.deadlineDayDue {
                if stopOnDeadline { return (.deadlineDay, played) }
                game.playWholeDeadlineDay()
            }
            if let line = game.simulateAheadStep() {
                report(line)
                played += 1
                if case .matches(let n) = target, played >= n { return (.done, played) }
            }
            if stopForMail {
                // New mail is inserted at the top, so only the head is checked.
                let fresh = Array(game.news.prefix(while: { !seen.contains($0.id) }))
                for item in fresh { seen.insert(item.id) }
                if let important = fresh.first(where: { game.isImportantMail($0) }) {
                    return (.mail(important.headline), played)
                }
            }
            steps += 1
        }
        return (.done, played)
    }
}

/// Stop, shared between the screen and the background sim.
final class SimStopFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    var isSet: Bool { lock.lock(); defer { lock.unlock() }; return value }
    func set() { lock.lock(); value = true; lock.unlock() }
}
