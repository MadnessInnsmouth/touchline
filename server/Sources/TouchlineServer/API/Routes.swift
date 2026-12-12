//
//  Routes.swift
//  TouchlineServer
//
//  The HTTP API. Managers authenticate with the token they were given when
//  they created or joined a league: `Authorization: Bearer <token>`.
//

import Foundation
import Hummingbird
import NIOCore

struct CreateLeagueRequest: Codable {
    var leagueName: String
    var managerName: String
    var clubKey: String
    var legs: Int?
    var roundDeadlineHours: Double?
}

struct JoinLeagueRequest: Codable {
    var inviteCode: String
    var managerName: String
    var clubKey: String
}

struct AddClubsRequest: Codable {
    var clubKeys: [String]
}

struct ReadyRequest: Codable {
    var ready: Bool
}

struct JoinedResponse: Codable {
    var leagueId: UUID
    var token: String
    var inviteCode: String
}

enum API {
    static func json<T: Encodable>(_ value: T, status: HTTPResponse.Status = .ok) throws -> Response {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(value)
        return Response(status: status,
                        headers: [.contentType: "application/json; charset=utf-8", .cacheControl: "no-store"],
                        body: .init(byteBuffer: ByteBuffer(bytes: data)))
    }

    /// Runs a handler, turning league errors into the right HTTP status.
    static func handle(_ body: () async throws -> Response) async throws -> Response {
        do {
            return try await body()
        } catch let error as LeagueError {
            let status: HTTPResponse.Status
            switch error {
            case .invalid: status = .badRequest
            case .forbidden: status = .forbidden
            case .notFound: status = .notFound
            case .conflict: status = .conflict
            }
            return try json(["error": error.description], status: status)
        } catch let error as DecodingError {
            return try json(["error": "The request was not understood: \(error.shortDescription)"], status: .badRequest)
        }
    }

    static func cleanName(_ raw: String, field: String) throws -> String {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...40).contains(name.count) else { throw LeagueError.invalid("\(field) must be 1 to 40 characters.") }
        guard !name.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) else {
            throw LeagueError.invalid("\(field) contains characters that are not allowed.")
        }
        return name
    }

    static func token(_ request: Request) -> String? {
        guard let header = request.headers[.authorization] else { return nil }
        let parts = header.split(separator: " ", maxSplits: 1)
        guard parts.count == 2, parts[0].lowercased() == "bearer" else { return nil }
        return String(parts[1])
    }

    static func leagueId(_ context: some RequestContext) throws -> UUID {
        guard let raw = context.parameters.get("id"), let id = UUID(uuidString: raw) else {
            throw LeagueError.notFound("No league with that id.")
        }
        return id
    }

    static func viewer(_ request: Request, in league: OnlineLeague) -> OnlineManager? {
        token(request).flatMap { league.manager(token: $0) }
    }

    static func requireManager(_ request: Request, in league: OnlineLeague) throws -> OnlineManager {
        guard let manager = viewer(request, in: league) else {
            throw LeagueError.forbidden("Sign in to this league first: your manager token is missing or wrong.")
        }
        return manager
    }
}

extension DecodingError {
    var shortDescription: String {
        switch self {
        case .keyNotFound(let key, _): return "missing \(key.stringValue)"
        case .typeMismatch(_, let c), .valueNotFound(_, let c), .dataCorrupted(let c):
            return c.codingPath.map(\.stringValue).joined(separator: ".").isEmpty ? c.debugDescription
                : "bad value for \(c.codingPath.map(\.stringValue).joined(separator: "."))"
        @unknown default: return "invalid JSON"
        }
    }
}

func buildRouter(store: LeagueStore) -> Router<BasicRequestContext> {
    let router = Router()
    router.middlewares.add(FileMiddleware("Public", searchForIndexHtml: true))

    router.get("api/health") { _, _ in
        try API.json(["status": "ok"])
    }

    router.get("api/catalog") { _, _ in
        try API.json(store.catalog.entries)
    }

    router.get("api/options") { _, _ in
        try API.json(OptionsView.current)
    }

    // Create a league; the creator is its host.
    router.post("api/leagues") { request, context in
        try await API.handle {
            let body = try await request.decode(as: CreateLeagueRequest.self, context: context)
            let name = try API.cleanName(body.leagueName, field: "League name")
            let manager = try API.cleanName(body.managerName, field: "Manager name")
            let legs = max(1, min(2, body.legs ?? 2))
            let deadline = max(0, min(24 * 14, body.roundDeadlineHours ?? 24))
            let (league, host) = try await store.create(name: name, legs: legs, deadlineHours: deadline,
                                                        hostName: manager, clubKey: body.clubKey)
            return try API.json(JoinedResponse(leagueId: league.id, token: host.token, inviteCode: league.inviteCode),
                                status: .created)
        }
    }

    // Join with an invite code, taking a club nobody else has.
    router.post("api/join") { request, context in
        try await API.handle {
            let body = try await request.decode(as: JoinLeagueRequest.self, context: context)
            let name = try API.cleanName(body.managerName, field: "Manager name")
            let found = try await store.league(inviteCode: body.inviteCode)
            guard let club = store.catalog.freshClub(key: body.clubKey) else { throw LeagueError.invalid("Unknown club.") }
            let manager = try await store.update(found.id) { league -> OnlineManager in
                guard league.status == .lobby else { throw LeagueError.conflict("This league has already started.") }
                guard league.managers.count < OnlineLeague.maxManagers else { throw LeagueError.conflict("This league is full.") }
                guard !league.managers.contains(where: { $0.name.lowercased() == name.lowercased() }) else {
                    throw LeagueError.conflict("A manager called \(name) is already in this league.")
                }
                if league.clubs.contains(where: { $0.id == club.id }) {
                    // A computer club can be taken over; a managed one cannot.
                    guard !league.isManaged(club.id) else { throw LeagueError.conflict("\(club.name) already has a manager.") }
                } else {
                    guard league.clubs.count < OnlineLeague.maxClubs else { throw LeagueError.conflict("This league is full.") }
                    league.clubs.append(club)
                }
                let manager = OnlineManager(id: UUID(), name: name, token: LeagueStore.makeToken(), clubId: club.id,
                                            isHost: false, ready: false)
                league.managers.append(manager)
                return manager
            }
            return try API.json(JoinedResponse(leagueId: found.id, token: manager.token, inviteCode: found.inviteCode),
                                status: .created)
        }
    }

    router.get("api/leagues/:id") { request, context in
        try await API.handle {
            let league = try await store.league(API.leagueId(context))
            return try API.json(LeagueView(league, viewer: API.viewer(request, in: league)))
        }
    }

    // Host: fill the league with clubs the computer runs.
    router.post("api/leagues/:id/clubs") { request, context in
        try await API.handle {
            let id = try API.leagueId(context)
            let body = try await request.decode(as: AddClubsRequest.self, context: context)
            let current = try await store.league(id)
            let host = try API.requireManager(request, in: current)
            guard host.isHost else { throw LeagueError.forbidden("Only the host can add clubs.") }
            let clubs = try body.clubKeys.prefix(OnlineLeague.maxClubs).map { key -> Club in
                guard let club = store.catalog.freshClub(key: key) else { throw LeagueError.invalid("Unknown club \(key).") }
                return club
            }
            let league = try await store.update(id) { league -> OnlineLeague in
                guard league.status == .lobby else { throw LeagueError.conflict("Clubs can only be added before the league starts.") }
                for club in clubs where !league.clubs.contains(where: { $0.id == club.id }) {
                    guard league.clubs.count < OnlineLeague.maxClubs else { throw LeagueError.conflict("A league can have at most \(OnlineLeague.maxClubs) clubs.") }
                    league.clubs.append(club)
                }
                return league
            }
            return try API.json(LeagueView(league, viewer: host))
        }
    }

    // Host: take out a computer club before the start.
    router.delete("api/leagues/:id/clubs/:clubId") { request, context in
        try await API.handle {
            let id = try API.leagueId(context)
            guard let clubId = context.parameters.get("clubId").flatMap(UUID.init(uuidString:)) else {
                throw LeagueError.notFound("No such club.")
            }
            let current = try await store.league(id)
            let host = try API.requireManager(request, in: current)
            guard host.isHost else { throw LeagueError.forbidden("Only the host can remove clubs.") }
            let league = try await store.update(id) { league -> OnlineLeague in
                guard league.status == .lobby else { throw LeagueError.conflict("The league has already started.") }
                guard !league.isManaged(clubId) else { throw LeagueError.conflict("That club has a manager.") }
                league.clubs.removeAll { $0.id == clubId }
                return league
            }
            return try API.json(LeagueView(league, viewer: host))
        }
    }

    router.post("api/leagues/:id/start") { request, context in
        try await API.handle {
            let id = try API.leagueId(context)
            let current = try await store.league(id)
            let host = try API.requireManager(request, in: current)
            guard host.isHost else { throw LeagueError.forbidden("Only the host can start the league.") }
            let league = try await store.update(id) { league -> OnlineLeague in
                try league.start(now: Date())
                return league
            }
            return try API.json(LeagueView(league, viewer: host))
        }
    }

    // Host: play the current round now, ready or not.
    router.post("api/leagues/:id/play") { request, context in
        try await API.handle {
            let id = try API.leagueId(context)
            let current = try await store.league(id)
            let host = try API.requireManager(request, in: current)
            guard host.isHost else { throw LeagueError.forbidden("Only the host can play a round early.") }
            let league = try await store.update(id) { league -> OnlineLeague in
                guard league.status == .running else { throw LeagueError.conflict("There is no round to play.") }
                league.playCurrentRound(now: Date())
                return league
            }
            return try API.json(LeagueView(league, viewer: host))
        }
    }

    router.get("api/leagues/:id/squad") { request, context in
        try await API.handle {
            let league = try await store.league(API.leagueId(context))
            let me = try API.requireManager(request, in: league)
            guard let club = league.club(me.clubId) else { throw LeagueError.notFound("Your club is missing.") }
            let next = LeagueView(league, viewer: me).fixtures.first {
                $0.round == league.currentRound && ($0.homeClubId == club.id || $0.awayClubId == club.id)
            }
            let players = club.players.sorted {
                let a = $0.primaryPosition, b = $1.primaryPosition
                if a.category != b.category { return Position.allCases.firstIndex(of: a)! < Position.allCases.firstIndex(of: b)! }
                return $0.overall > $1.overall
            }
            return try API.json(SquadView(clubId: club.id, clubName: club.name, players: players.map(PlayerView.init),
                                          tactics: TacticsView(club.tactics), nextFixture: next))
        }
    }

    router.put("api/leagues/:id/tactics") { request, context in
        try await API.handle {
            let id = try API.leagueId(context)
            let body = try await request.decode(as: TacticsRequest.self, context: context)
            let current = try await store.league(id)
            let me = try API.requireManager(request, in: current)
            let tactics = try await store.update(id) { league -> TacticsView in
                guard league.status != .finished else { throw LeagueError.conflict("The season is over.") }
                try league.setTactics(body, forClub: me.clubId)
                return TacticsView(league.club(me.clubId)!.tactics)
            }
            return try API.json(tactics)
        }
    }

    // Ready for the round: when every manager is, it is played at once.
    router.post("api/leagues/:id/ready") { request, context in
        try await API.handle {
            let id = try API.leagueId(context)
            let body = try await request.decode(as: ReadyRequest.self, context: context)
            let current = try await store.league(id)
            let me = try API.requireManager(request, in: current)
            try await store.update(id) { league in
                guard league.status == .running else { throw LeagueError.conflict("There is no round to get ready for.") }
                if let i = league.managers.firstIndex(where: { $0.id == me.id }) { league.managers[i].ready = body.ready }
            }
            await store.playDueRounds()
            let league = try await store.league(id)
            return try API.json(LeagueView(league, viewer: API.viewer(request, in: league)))
        }
    }

    router.get("api/leagues/:id/matches/:fixtureId") { request, context in
        try await API.handle {
            let league = try await store.league(API.leagueId(context))
            guard let fid = context.parameters.get("fixtureId").flatMap(UUID.init(uuidString:)),
                  let fixture = league.fixtures.first(where: { $0.id == fid }) else {
                throw LeagueError.notFound("No such match.")
            }
            return try API.json(MatchView(fixture, in: league))
        }
    }

    return router
}
