import XCTest
@testable import TouchlineServer

final class LeagueTests: XCTestCase {
    private func makeClub(_ name: String) -> Club {
        var club = Club(name: name, shortName: String(name.prefix(3)).uppercased(), stadium: "\(name) Park",
                        stadiumCapacity: 20_000, city: name, primaryColor: "#123456", secondaryColor: "#FFFFFF",
                        leagueTier: .eng2, reputation: 60,
                        players: DataLoader.generateProceduralSquad(targetCount: 24, tier: .eng2))
        _ = club.ensureGoalkeepers()
        club.autoPickStartingXI()
        return club
    }

    private func makeLeague(clubs n: Int, managed: Int, legs: Int = 2) -> OnlineLeague {
        let clubs = (0..<n).map { makeClub("Club \($0)") }
        let managers = clubs.prefix(managed).enumerated().map { i, club in
            OnlineManager(id: UUID(), name: "Manager \(i)", token: LeagueStore.makeToken(), clubId: club.id, isHost: i == 0, ready: false)
        }
        return OnlineLeague(id: UUID(), name: "Test League", inviteCode: LeagueStore.makeInviteCode(), createdAt: Date(),
                            status: .lobby, legs: legs, roundDeadlineHours: 24, currentRound: 0, roundOpenedAt: nil,
                            managers: Array(managers), clubs: clubs, fixtures: [])
    }

    func testRoundRobinPairsEveryoneOncePerLeg() {
        for n in 2...9 {
            let ids = (0..<n).map { _ in UUID() }
            let fixtures = OnlineLeague.roundRobin(clubIds: ids, legs: 2)
            XCTAssertEqual(fixtures.count, n * (n - 1), "\(n) clubs")
            var pairs: [String: Int] = [:]
            for f in fixtures { pairs["\(f.homeClubId)-\(f.awayClubId)", default: 0] += 1 }
            XCTAssertTrue(pairs.values.allSatisfy { $0 == 1 }, "each home/away pairing once with \(n) clubs")
            // Nobody plays twice in a round.
            for round in Set(fixtures.map(\.round)) {
                let playing = fixtures.filter { $0.round == round }.flatMap { [$0.homeClubId, $0.awayClubId] }
                XCTAssertEqual(playing.count, Set(playing).count)
            }
        }
    }

    func testSeasonPlaysToTheEnd() throws {
        var league = makeLeague(clubs: 5, managed: 2)
        try league.start(now: Date())
        XCTAssertEqual(league.status, .running)
        var guardRounds = 0
        while league.status == .running && guardRounds < 50 {
            league.playCurrentRound(now: Date())
            guardRounds += 1
        }
        XCTAssertEqual(league.status, .finished)
        XCTAssertTrue(league.fixtures.allSatisfy { $0.result != nil })
        let table = league.table
        XCTAssertEqual(table.count, 5)
        XCTAssertTrue(table.allSatisfy { $0.played == 8 })
        XCTAssertEqual(table.map(\.goalsFor).reduce(0, +), table.map(\.goalsAgainst).reduce(0, +))
        // Encodes and decodes (what the store writes to disk).
        let data = try JSONEncoder().encode(league)
        let back = try JSONDecoder().decode(OnlineLeague.self, from: data)
        XCTAssertEqual(back.table.map(\.points), table.map(\.points))
    }

    func testRoundIsDueWhenEveryoneIsReady() throws {
        var league = makeLeague(clubs: 4, managed: 2)
        try league.start(now: Date())
        XCTAssertFalse(league.roundIsDue(now: Date()))
        league.managers[0].ready = true
        XCTAssertFalse(league.roundIsDue(now: Date()))
        league.managers[1].ready = true
        XCTAssertTrue(league.roundIsDue(now: Date()))
        league.managers[1].ready = false
        XCTAssertTrue(league.roundIsDue(now: Date().addingTimeInterval(25 * 3600)), "the deadline plays the round")
    }

    func testManagersLineupIsPlayedAndValidated() throws {
        var league = makeLeague(clubs: 4, managed: 1)
        try league.start(now: Date())
        let club = league.clubs[0]
        let available = club.players.filter(\.isAvailable)
        let keeper = available.first { $0.primaryPosition == .GK }!
        let outfield = available.filter { $0.primaryPosition != .GK }.sorted { $0.overall < $1.overall }
        // The eleven weakest outfielders with a keeper: not what the AI would pick.
        let xi = [keeper.id] + outfield.prefix(10).map(\.id)
        try league.setTactics(TacticsRequest(formation: "3-5-2", mentality: "attacking", startingXI: xi), forClub: club.id)
        XCTAssertEqual(league.clubs[0].tactics.formation, .f352)
        XCTAssertEqual(league.clubs[0].tactics.startingXI, xi)

        XCTAssertThrowsError(try league.setTactics(TacticsRequest(startingXI: Array(xi.prefix(10))), forClub: club.id))
        XCTAssertThrowsError(try league.setTactics(TacticsRequest(startingXI: Array(xi.prefix(10)) + [UUID()]), forClub: club.id))
        XCTAssertThrowsError(try league.setTactics(TacticsRequest(formation: "9-0-1"), forClub: club.id))

        league.playCurrentRound(now: Date())
        let fixture = league.fixtures.first { $0.round == 1 && ($0.homeClubId == club.id || $0.awayClubId == club.id) }!
        let kickOff = fixture.result!.events.contains { $0.type == .kickOff }
        XCTAssertTrue(kickOff)
        // His chosen eleven started: every one of them has a rating.
        for id in xi { XCTAssertNotNil(fixture.result!.playerRatings[id]) }
    }
}

final class StoreTests: XCTestCase {
    func testLeaguesSurviveARestart() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("tl-\(UUID().uuidString)")
        var club = Club(name: "Alpha", shortName: "ALP", stadium: "A", stadiumCapacity: 1000, city: "A",
                        primaryColor: "#000000", secondaryColor: "#FFFFFF", leagueTier: .eng3, reputation: 50,
                        players: DataLoader.generateProceduralSquad(targetCount: 22, tier: .eng3))
        club.autoPickStartingXI()
        var other = Club(name: "Beta", shortName: "BET", stadium: "B", stadiumCapacity: 1000, city: "B",
                         primaryColor: "#000000", secondaryColor: "#FFFFFF", leagueTier: .eng3, reputation: 50,
                         players: DataLoader.generateProceduralSquad(targetCount: 22, tier: .eng3))
        other.autoPickStartingXI()
        let catalog = ClubCatalog(clubs: [club, other])
        let store = try LeagueStore(directory: dir, catalog: catalog, maxLeagues: 5)
        let (league, host) = try await store.create(name: "Restart", legs: 1, deadlineHours: 0, hostName: "H",
                                                     clubKey: ClubCatalog.key(for: club))
        try await store.update(league.id) { l in
            l.clubs.append(catalog.freshClub(key: ClubCatalog.key(for: other))!)
            try l.start(now: Date())
            l.playCurrentRound(now: Date())
        }
        let reopened = try LeagueStore(directory: dir, catalog: catalog, maxLeagues: 5)
        let count = await reopened.count
        XCTAssertEqual(count, 1)
        let back = try await reopened.league(league.id)
        XCTAssertEqual(back.manager(token: host.token)?.name, "H")
        XCTAssertEqual(back.status, .finished)
    }
}
