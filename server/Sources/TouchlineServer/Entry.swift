//
//  Entry.swift
//  TouchlineServer
//
//  Configuration comes from the environment:
//    HOST            address to listen on (default 0.0.0.0)
//    PORT            port (default 8080)
//    TOUCHLINE_DATA  folder for league files (default ./data)
//    MAX_LEAGUES     how many leagues the server will hold (default 50)
//
//  The game's datapack (the JSON files in Touchline/Data/Resources) must sit
//  next to the executable, where the app's DataLoader looks for it.
//

import Foundation
import Hummingbird

@main
struct TouchlineServerMain {
    static func main() async throws {
        // Line-buffered output, so messages reach `docker logs` straight away.
        setvbuf(stdout, nil, _IOLBF, 0)
        let env = ProcessInfo.processInfo.environment
        let host = env["HOST"] ?? "0.0.0.0"
        let port = Int(env["PORT"] ?? "") ?? 8080
        let dataDir = URL(fileURLWithPath: env["TOUCHLINE_DATA"] ?? "data", isDirectory: true)
        let maxLeagues = Int(env["MAX_LEAGUES"] ?? "") ?? 50

        let (clubs, _) = DataLoader.loadAllData()
        guard clubs.count > 1 else {
            print("The datapack did not load: put the JSON files from Touchline/Data/Resources next to the executable.")
            exit(1)
        }
        let catalog = ClubCatalog(clubs: clubs)
        let store = try LeagueStore(directory: dataDir, catalog: catalog, maxLeagues: maxLeagues)
        print("Touchline league server: \(catalog.entries.count) clubs, \(await store.count) leagues, data in \(dataDir.path)")

        // The clock: rounds whose deadline has passed are played.
        Task {
            while true {
                try? await Task.sleep(nanoseconds: 30 * 1_000_000_000)
                await store.playDueRounds()
            }
        }

        let app = Application(
            router: buildRouter(store: store),
            configuration: .init(address: .hostname(host, port: port), serverName: "Touchline")
        )
        try await app.runService()
    }
}
