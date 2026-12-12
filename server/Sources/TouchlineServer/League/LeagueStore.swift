//
//  LeagueStore.swift
//  TouchlineServer
//
//  Holds every league in memory and on disk (one JSON file per league,
//  written atomically after each change). An actor, so two requests can
//  never change the same league at once.
//

import Foundation

/// The clubs managers can choose from: every club in the game's datapack.
/// Ids in the datapack are made fresh on each load, so clubs are chosen by a
/// stable key built from their league and name.
/// Never changes once built, so it is safe to share between requests.
struct ClubCatalog: @unchecked Sendable {
    struct Entry: Codable {
        var key: String
        var name: String
        var league: String
        var country: String
        var reputation: Int
        var squadRating: Int
    }

    let entries: [Entry]
    private let clubsByKey: [String: Club]

    init(clubs: [Club]) {
        var byKey: [String: Club] = [:]
        var list: [Entry] = []
        for club in clubs {
            let key = Self.key(for: club)
            guard byKey[key] == nil else { continue }
            byKey[key] = club
            let best = club.players.map(\.overall).sorted(by: >).prefix(11)
            list.append(Entry(key: key, name: club.name, league: club.leagueTier.displayName,
                              country: club.leagueTier.country.displayName, reputation: club.reputation,
                              squadRating: best.isEmpty ? 0 : best.reduce(0, +) / best.count))
        }
        clubsByKey = byKey
        entries = list.sorted { ($0.country, $0.league, $0.name) < ($1.country, $1.league, $1.name) }
    }

    static func key(for club: Club) -> String {
        let slug = club.name.lowercased().map { $0.isLetter || $0.isNumber ? String($0) : "-" }.joined()
        return "\(club.leagueTier.rawValue)-\(slug)"
    }

    /// A copy of the club, as the datapack has it, for a new league.
    func freshClub(key: String) -> Club? {
        guard var club = clubsByKey[key] else { return nil }
        club.isUserClub = false
        club.seasonResults = []
        _ = club.ensureGoalkeepers()
        club.autoPickStartingXI()
        return club
    }
}

actor LeagueStore {
    private var leagues: [UUID: OnlineLeague] = [:]
    private let directory: URL
    nonisolated let catalog: ClubCatalog
    let maxLeagues: Int

    init(directory: URL, catalog: ClubCatalog, maxLeagues: Int) throws {
        self.directory = directory
        self.catalog = catalog
        self.maxLeagues = maxLeagues
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        var loaded: [UUID: OnlineLeague] = [:]
        for file in files where file.pathExtension == "json" {
            guard let data = try? Data(contentsOf: file),
                  let league = try? decoder.decode(OnlineLeague.self, from: data) else {
                print("Skipping unreadable league file \(file.lastPathComponent)")
                continue
            }
            loaded[league.id] = league
        }
        leagues = loaded
    }

    var count: Int { leagues.count }

    func league(_ id: UUID) throws -> OnlineLeague {
        guard let league = leagues[id] else { throw LeagueError.notFound("No league with that id.") }
        return league
    }

    func league(inviteCode: String) throws -> OnlineLeague {
        let code = inviteCode.uppercased().trimmingCharacters(in: .whitespaces)
        guard let league = leagues.values.first(where: { $0.inviteCode == code }) else {
            throw LeagueError.notFound("No league with that invite code.")
        }
        return league
    }

    /// Changes a league and saves it. Nothing is kept if `change` throws.
    @discardableResult
    func update<T>(_ id: UUID, _ change: (inout OnlineLeague) throws -> T) throws -> T {
        guard var league = leagues[id] else { throw LeagueError.notFound("No league with that id.") }
        let value = try change(&league)
        try save(league)
        leagues[id] = league
        return value
    }

    func create(name: String, legs: Int, deadlineHours: Double, hostName: String, clubKey: String) throws -> (OnlineLeague, OnlineManager) {
        guard leagues.count < maxLeagues else { throw LeagueError.conflict("This server is full. Ask its owner to make room.") }
        guard let club = catalog.freshClub(key: clubKey) else { throw LeagueError.invalid("Unknown club.") }
        let host = OnlineManager(id: UUID(), name: hostName, token: Self.makeToken(), clubId: club.id, isHost: true, ready: false)
        var code = Self.makeInviteCode()
        while leagues.values.contains(where: { $0.inviteCode == code }) { code = Self.makeInviteCode() }
        let league = OnlineLeague(
            id: UUID(), name: name, inviteCode: code, createdAt: Date(), status: .lobby,
            legs: legs, roundDeadlineHours: deadlineHours, currentRound: 0, roundOpenedAt: nil,
            managers: [host], clubs: [club], fixtures: []
        )
        try save(league)
        leagues[league.id] = league
        return (league, host)
    }

    /// Plays every round that is due. Called by the clock and after a
    /// manager says they are ready.
    func playDueRounds(now: Date = Date()) {
        for id in leagues.keys {
            guard var league = leagues[id], league.roundIsDue(now: now) else { continue }
            league.playCurrentRound(now: now)
            do {
                try save(league)
                leagues[id] = league
            } catch {
                print("Could not save league \(id): \(error)")
            }
        }
    }

    // MARK: - Disk

    private func save(_ league: OnlineLeague) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(league)
        let url = directory.appendingPathComponent("\(league.id.uuidString).json")
        try data.write(to: url, options: .atomic)
        // League files hold every manager's token.
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    // MARK: - Secrets

    static func makeToken() -> String {
        var rng = SystemRandomNumberGenerator()
        return (0..<4).map { _ in String(format: "%016llx", rng.next() as UInt64) }.joined()
    }

    /// Six characters without look-alikes (no 0/O, 1/I/L).
    static func makeInviteCode() -> String {
        let alphabet = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
        var rng = SystemRandomNumberGenerator()
        return String((0..<6).map { _ in alphabet[Int(rng.next(upperBound: UInt(alphabet.count)))] })
    }
}
