//
//  LeagueEconomy.swift
//  Touchline
//
//  The money each division really pays, in pounds: central broadcast and
//  commercial distributions (an equal share for everyone, more for the big
//  draws, merit money by final position), parachute payments, typical club
//  turnover and cup prize money. Figures follow the 2024/25 season's
//  published distributions (Premier League, EFL, LaLiga, Lega Serie A, DFL,
//  LFP, UEFA and national leagues) converted at €1.17 to the pound; where a
//  league publishes nothing, they are estimates from club accounts.
//

import Foundation

public struct LeagueEconomy {
    /// Central money every club in the division receives in a season.
    public let equalShare: Int
    /// The most a club gets on top for its pull: live-TV facility fees,
    /// audience shares, or individually sold rights where a league has no
    /// collective deal. The smallest club gets none of it.
    public let starShare: Int
    /// Merit money paid at the end of the season to the champion and to the
    /// bottom club; the places in between follow `meritCurve` (1 = straight
    /// line, as in England; above 1 = weighted to the top, as in Spain).
    public let meritTop: Int
    public let meritBottom: Int
    public let meritCurve: Double
    /// Parachute payments for clubs relegated from this division, by season
    /// after relegation.
    public let parachute: [Int]
    /// Typical total turnover for the division's smallest, median and
    /// biggest clubs, at the reputations those clubs have in the shipped data.
    public let revenue: [(reputation: Int, turnover: Int)]

    // MARK: Money for a given club

    /// How big a draw a club is in its division: 0 for the smallest, 1 for
    /// the biggest. Squared, so the star money goes to the few genuine giants.
    func pull(reputation: Int) -> Double {
        guard let low = revenue.first?.reputation, let high = revenue.last?.reputation, high > low else { return 0 }
        let x = max(0, min(1.15, Double(reputation - low) / Double(high - low)))
        return x * x
    }

    /// Central money paid through the season (the weekly broadcast line):
    /// the equal share and the club's star share. Merit comes at the end.
    public func centralIncome(reputation: Int) -> Int {
        equalShare + Int(Double(starShare) * pull(reputation: reputation))
    }

    /// Merit payment for a final position (1-based) in a division of `clubs`.
    public func merit(position: Int, of clubs: Int) -> Int {
        guard clubs > 1 else { return meritTop }
        let x = Double(clubs - max(1, min(clubs, position))) / Double(clubs - 1)
        return meritBottom + Int(Double(meritTop - meritBottom) * pow(x, meritCurve))
    }

    /// Typical annual turnover for a club of this reputation, interpolated
    /// (in log terms) between the division's anchors.
    public func turnover(reputation: Int) -> Int {
        guard revenue.count >= 2 else { return revenue.first?.turnover ?? 1_000_000 }
        let r = Double(reputation)
        func lerp(_ a: (reputation: Int, turnover: Int), _ b: (reputation: Int, turnover: Int)) -> Double {
            let t = (r - Double(a.reputation)) / Double(max(1, b.reputation - a.reputation))
            return exp(log(Double(a.turnover)) + t * (log(Double(b.turnover)) - log(Double(a.turnover))))
        }
        let value: Double
        if r <= Double(revenue[1].reputation) {
            value = max(Double(revenue[0].turnover) * 0.6, lerp(revenue[0], revenue[1]))
        } else {
            value = min(Double(revenue[2].turnover) * 1.4, lerp(revenue[1], revenue[2]))
        }
        return max(250_000, Int(value))
    }

    // MARK: The divisions

    private static let m = 1_000_000.0

    private static func make(equal: Double, star: Double = 0, merit: (Double, Double) = (0, 0), curve: Double = 1,
                             parachute: [Double] = [], revenue: [(Int, Double)]) -> LeagueEconomy {
        LeagueEconomy(equalShare: Int(equal * m), starShare: Int(star * m),
                      meritTop: Int(merit.0 * m), meritBottom: Int(merit.1 * m), meritCurve: curve,
                      parachute: parachute.map { Int($0 * m) },
                      revenue: revenue.map { (reputation: $0.0, turnover: Int($0.1 * m)) })
    }

    /// The money in a division. Amounts in £ millions.
    public static func of(_ tier: LeagueTier) -> LeagueEconomy {
        switch tier {
        // England. Premier League 2024/25: £96.9m equal share plus at least
        // £8.9m of facility fees; up to £16m more for clubs shown live most
        // often; merit £2.66m a place (£53.1m to the champion). 12th place
        // came to about £136m in all. EFL clubs share a flat pot plus
        // Premier League solidarity money; parachutes £49m, then £40m.
        case .eng1: return make(equal: 105.8, star: 16, merit: (53.1, 2.65), parachute: [49, 40],
                                revenue: [(56, 150), (79, 195), (97, 700)])
        case .eng2: return make(equal: 8.4, star: 2, revenue: [(46, 16), (56, 30), (80, 75)])
        case .eng3: return make(equal: 1.8, star: 0.2, revenue: [(36, 4), (47, 8.5), (66, 28)])
        case .eng4: return make(equal: 1.2, star: 0.2, revenue: [(34, 3), (39, 5.5), (48, 14)])

        // Spain. LaLiga: half equal, a quarter by results (weighted to the
        // top: 17% of that pot to the champion, 0.25% to 20th), a quarter by
        // audience. Barcelona €156m, mid-table €43-48m, bottom €41.5m.
        case .esp1: return make(equal: 31, star: 60, merit: (42, 0.7), curve: 2.2, parachute: [15],
                                revenue: [(53, 52), (65, 90), (96, 900)])
        case .esp2: return make(equal: 5, star: 3, revenue: [(49, 10), (52, 15), (67, 40)])
        case .esp3: return make(equal: 0.5, star: 0.3, revenue: [(40, 2.5), (45, 4), (55, 9)])
        case .esp4: return make(equal: 0.1, star: 0.1, revenue: [(35, 0.8), (40, 1.5), (50, 3)])

        // Italy. Serie A: 50% equal, 28% results, 22% audience. Napoli
        // €67.8m as champions, Torino €38.6m, Monza €25.6m.
        case .ita1: return make(equal: 21, star: 24, merit: (17, 0.3), curve: 1.5, parachute: [13],
                                revenue: [(51, 38), (68, 80), (90, 470)])
        case .ita2: return make(equal: 5.5, star: 1.5, revenue: [(50, 8), (53, 12), (62, 30)])
        case .ita3: return make(equal: 0.4, star: 0.2, revenue: [(40, 2), (46, 3.5), (55, 8)])
        case .ita4: return make(equal: 0.1, star: 0.1, revenue: [(35, 0.6), (40, 1.2), (48, 2.5)])

        // Germany. DFL: half equal, 43% by five-season performance. Bayern
        // €70.6m, Gladbach €53.5m, Augsburg €46.6m, promoted Kiel €29.4m.
        case .ger1: return make(equal: 30, star: 10, merit: (20, 2), revenue: [(54, 85), (69, 155), (94, 860)])
        case .ger2: return make(equal: 8, star: 6, merit: (4, 0.5), revenue: [(55, 20), (57, 32), (68, 75)])
        case .ger3: return make(equal: 1.1, star: 0.3, revenue: [(47, 6), (51, 12), (60, 26)])
        case .ger4: return make(equal: 0.15, star: 0.1, revenue: [(38, 1), (44, 2), (52, 4)])

        // France. After the broadcast-deal collapse Ligue 1 shared only
        // about €190m of domestic money: PSG about €22m, the lowest €5m.
        case .fra1: return make(equal: 5, star: 8, merit: (7, 0.2), curve: 1.4,
                                revenue: [(48, 34), (67, 68), (95, 690)])
        case .fra2: return make(equal: 1.2, star: 0.8, revenue: [(46, 8), (48, 12), (62, 30)])
        case .fra3: return make(equal: 0.2, star: 0.1, revenue: [(38, 2), (43, 3.5), (52, 7)])
        case .fra4: return make(equal: 0.05, star: 0.05, revenue: [(33, 0.6), (38, 1), (45, 2)])

        // Portugal sells TV rights club by club: Benfica about €57m a year,
        // mid-table clubs €3-5m. Revenue: Benfica €200m+, average €34m.
        case .por1: return make(equal: 3, star: 75, revenue: [(46, 6), (52, 14), (85, 190)])
        // Netherlands: ESPN's €150m a year; PSV €14.5m, Ajax €13m.
        case .ned1: return make(equal: 3.5, star: 6, merit: (3, 0.2), revenue: [(42, 10), (53, 30), (79, 145)])
        case .ned2: return make(equal: 0.5, star: 0.2, revenue: [(49, 3), (53, 5), (55, 8)])
        // Turkey: about $140m shared; Galatasaray $17.1m as champions.
        case .tur1: return make(equal: 2.4, star: 4, merit: (8, 1), revenue: [(49, 10), (54, 21), (78, 200)])
        case .tur2: return make(equal: 0.6, star: 0.2, revenue: [(48, 3), (51, 5), (55, 9)])
        // Scotland: SPFL distribution, about £3.3m to the champions.
        case .sco1: return make(equal: 0.6, merit: (2.8, 0.5), revenue: [(33, 6), (43, 20), (73, 135)])
        case .sco2: return make(equal: 0.3, merit: (0.4, 0.1), revenue: [(31, 1.5), (33, 2.5), (38, 6)])
        case .bel1: return make(equal: 2.5, star: 3, merit: (3, 0.3), revenue: [(46, 12), (57, 26), (71, 145)])
        case .aut1: return make(equal: 1.8, star: 1, merit: (1.5, 0.2), revenue: [(38, 7), (42, 12), (69, 134)])
        case .sui1: return make(equal: 1.1, star: 0.5, merit: (1, 0.1), revenue: [(39, 10), (50, 21), (61, 80)])
        case .sui2: return make(equal: 0.15, revenue: [(45, 2), (48, 3), (51, 6)])
        case .cro1: return make(equal: 0.7, merit: (0.5, 0.05), revenue: [(37, 3), (43, 9), (61, 50)])
        case .cze1: return make(equal: 1.2, star: 0.6, merit: (0.8, 0.1), revenue: [(36, 3), (42, 7), (63, 48)])
        case .den1: return make(equal: 2.5, star: 1.5, merit: (1.5, 0.2), revenue: [(41, 7), (48, 15), (62, 100)])
        case .gre1: return make(equal: 1, star: 10, revenue: [(40, 4), (43, 9), (67, 105)])
        case .nor1: return make(equal: 1.4, star: 0.6, merit: (1.5, 0.2), revenue: [(38, 4), (44, 9), (59, 55)])
        // Poland: PLN 300m+ pot; Lech PLN 36.1m as champions.
        case .pol1: return make(equal: 2, star: 1.5, merit: (4.5, 0.3), revenue: [(35, 6), (44, 14), (59, 46)])
        case .rou1: return make(equal: 1.2, star: 0.5, merit: (1.2, 0.1), revenue: [(32, 3), (40, 7), (55, 38)])
        // Russia: Krasnodar about RUB 1.2bn as champions, last about RUB 300m.
        case .rus1: return make(equal: 2.8, star: 1.5, merit: (7, 0.2), revenue: [(47, 15), (54, 45), (71, 220)])
        case .srb1: return make(equal: 0.3, star: 0.5, merit: (0.2, 0), revenue: [(37, 1), (42, 5), (64, 70)])
        case .swe1: return make(equal: 1.4, star: 0.4, merit: (0.8, 0.1), revenue: [(37, 6), (44, 12), (52, 60)])
        case .ukr1: return make(equal: 0.3, star: 0.3, merit: (0.2, 0), revenue: [(35, 2), (43, 8), (71, 70)])
        // Japan: ¥250m to every J1 club, with performance money on top.
        case .jpn1: return make(equal: 1.3, star: 0.5, merit: (3.5, 0), revenue: [(41, 14), (45, 29), (51, 51)])
        case .jpn2: return make(equal: 0.5, revenue: [(35, 5), (40, 9), (45, 13)])
        case .kor1: return make(equal: 1.5, merit: (0.5, 0), revenue: [(37, 7), (41, 16), (47, 32)])
        // Australia: about AUD 530k to each A-League club.
        case .aus1: return make(equal: 0.26, merit: (0.1, 0), revenue: [(38, 4), (42, 7), (45, 15)])
        case .ksa1: return make(equal: 3, star: 2, merit: (2.5, 0.2), revenue: [(40, 12), (45, 30), (69, 250)])
        // Mexico: clubs sell their own rights.
        case .mex1: return make(equal: 4, star: 25, revenue: [(48, 13), (56, 32), (68, 120)])
        // MLS: Apple's $250m a year, shared equally.
        case .usa1: return make(equal: 6.2, revenue: [(49, 28), (56, 47), (61, 135)])
        case .usa2: return make(equal: 0.1, revenue: [(45, 3), (49, 6), (51, 11)])
        // Brazil: equal, performance and audience thirds; Flamengo far ahead.
        case .bra1: return make(equal: 10, star: 30, merit: (10, 1), revenue: [(46, 16), (63, 60), (77, 285)])
        case .bra2: return make(equal: 2, star: 1, revenue: [(54, 5), (56, 10), (59, 20)])
        case .arg1: return make(equal: 1.8, star: 4, merit: (0.5, 0), revenue: [(36, 6), (51, 25), (71, 140)])
        // Second and third tiers added with their own figures. Sourced:
        // Série B pays R$14.9m (about £2m) a club in 2026, Série C about
        // R$1.5m; Russia's First League clubs turn over about RUB 830m
        // (£7.8m) on average with next to no TV money; Poland's I liga about
        // £4m a club; the Superettan's TV deal about £0.6m a club. The rest
        // are estimates of typical turnover below each top flight.
        case .bra3: return make(equal: 0.2, revenue: [(40, 0.8), (46, 2), (52, 5)])
        // Women's football. WSL clubs turned over £90m between them in
        // 2024-25, the top four 71% of it; the league body's revenue was
        // £17.4m. Liga F's DAZN deal is €7m a year (half equal, a quarter by
        // position, a quarter by audience); the Frauen-Bundesliga shares
        // €4.7m of TV money equally. NWSL clubs share a media deal of about
        // $60m a year. Club turnovers below the very top are estimates.
        case .engW1: return make(equal: 1.0, star: 0.5, revenue: [(45, 2), (60, 4), (90, 20)])
        case .engW2: return make(equal: 0.15, revenue: [(35, 0.5), (42, 1), (50, 2.5)])
        case .espW1: return make(equal: 0.2, star: 0.1, merit: (0.3, 0.02), revenue: [(45, 1), (55, 2), (95, 15)])
        case .gerW1: return make(equal: 0.28, revenue: [(45, 1), (58, 2.5), (88, 10)])
        case .fraW1: return make(equal: 0.1, revenue: [(45, 0.8), (55, 2), (95, 12)])
        case .itaW1: return make(equal: 0.1, revenue: [(40, 0.5), (55, 1.5), (85, 6)])
        case .usaW1: return make(equal: 3.2, revenue: [(55, 12), (70, 20), (85, 35)])
        case .rus2: return make(equal: 0.1, revenue: [(31, 2.5), (38, 6), (46, 20)])
        case .pol2: return make(equal: 0.4, revenue: [(29, 1.5), (36, 3.5), (44, 9)])
        case .swe2: return make(equal: 0.6, revenue: [(26, 1.2), (31, 2.5), (37, 6)])
        case .sco3: return make(equal: 0.15, revenue: [(25, 0.8), (28, 1.5), (31, 3)])
        case .sco4: return make(equal: 0.1, revenue: [(20, 0.4), (21, 0.8), (23, 1.5)])
        case .por2: return make(equal: 0.6, revenue: [(32, 1.5), (38, 3), (46, 8)])
        case .bel2: return make(equal: 0.4, revenue: [(33, 2), (38, 4), (44, 9)])
        case .aut2: return make(equal: 0.2, revenue: [(27, 0.8), (32, 1.5), (38, 4)])
        case .jpn3: return make(equal: 0.2, revenue: [(28, 1.5), (31, 3), (35, 5)])
        case .kor2: return make(equal: 0.3, revenue: [(26, 2), (31, 4), (38, 8)])
        case .ksa2: return make(equal: 0.3, revenue: [(30, 1), (35, 2.5), (40, 6)])
        case .mex2: return make(equal: 0.4, revenue: [(35, 1), (40, 2), (46, 5)])
        case .usa3: return make(equal: 0.05, revenue: [(34, 0.8), (38, 1.5), (42, 3)])
        case .arg2: return make(equal: 0.2, revenue: [(35, 0.8), (40, 1.5), (48, 4)])
        default: return lowerDivision(tier)
        }
    }

    /// Divisions with no figures of their own: a share of the top flight.
    private static func lowerDivision(_ tier: LeagueTier) -> LeagueEconomy {
        let top = of(LeagueTier.pyramid(for: tier.country).first ?? .eng1)
        let scale: Double
        switch tier.level {
        case 2: scale = 0.15
        case 3: scale = 0.05
        default: scale = 0.02
        }
        func s(_ v: Int) -> Int { Int(Double(v) * scale) }
        return LeagueEconomy(equalShare: s(top.equalShare), starShare: s(top.starShare) / 2,
                             meritTop: 0, meritBottom: 0, meritCurve: 1, parachute: [],
                             revenue: top.revenue.map { (reputation: $0.reputation - 12, turnover: max(300_000, s($0.turnover))) })
    }
}

// MARK: - Cup prize money

public enum CupMoney {
    /// What a club wins for getting through a round of a domestic cup
    /// (round 0 is the first round played), and what the beaten finalist
    /// and semi-finalists collect.
    public static func prize(for cup: DomesticCupState, roundIndex: Int, winner: Bool) -> Int {
        let fromFinal = cup.rounds.count - 1 - roundIndex     // 0 = final, 1 = semi-final, ...
        let table = winnerAmounts(cup)
        let won = fromFinal < table.count ? table[fromFinal] : (table.last ?? 0) / 2
        if winner { return won }
        // Runners-up: half the final winner's prize; beaten semi-finalists
        // half what the winners of the semi earn. Earlier losers get nothing.
        switch fromFinal {
        case 0: return Int(Double(won) * (cup.country == .germany ? 0.67 : 0.5))
        case 1: return won / 2
        default: return 0
        }
    }

    /// Prize for winning each round, counted back from the final.
    private static func winnerAmounts(_ cup: DomesticCupState) -> [Int] {
        switch cup.kind {
        case .national:
            switch cup.country {
            // FA Cup 2024/25: £2m, £1m, £450k, £225k, £120k, £115k, £75k, £45k.
            case .england: return [2_000_000, 1_000_000, 450_000, 225_000, 120_000, 115_000, 75_000, 45_000]
            // DFB-Pokal: €4.32m final, €3.35m, €1.68m, €838k, €419k, €209k.
            case .germany: return [3_690_000, 2_860_000, 1_430_000, 716_000, 358_000, 179_000]
            default: return geometric(total: nationalCupWinnerTotal(cup.country), rounds: cup.rounds.count)
            }
        case .league:
            switch cup.country {
            // EFL Cup: £100k to the winner, a few thousand a round before.
            case .england: return [100_000, 25_000, 25_000, 20_000, 15_000, 10_000, 5_000]
            case .portugal: return geometric(total: 700_000, rounds: cup.rounds.count)
            case .japan: return geometric(total: 900_000, rounds: cup.rounds.count)
            default: return geometric(total: 300_000, rounds: cup.rounds.count)
            }
        case .trophy:
            return geometric(total: cup.country == .england ? 150_000 : 60_000, rounds: cup.rounds.count)
        case .superCup:
            switch cup.country {
            case .england: return [0]                         // the Community Shield pays nothing
            case .spain: return [7_700_000, 1_300_000]        // Supercopa (in Saudi Arabia)
            case .italy: return [6_800_000, 1_400_000]        // Supercoppa: €8m to the winner
            case .brazil: return [1_500_000]
            default: return [150_000]
            }
        }
    }

    /// A winner's total spread over the rounds, about half of it in the final.
    private static func geometric(total: Int, rounds: Int) -> [Int] {
        let r = max(1, rounds)
        let first = Double(total) / (2 * (1 - pow(0.5, Double(r))))
        return (0..<r).map { Int(first * pow(0.5, Double($0))) }
    }

    /// What winning the national cup is worth in all, in pounds.
    private static func nationalCupWinnerTotal(_ country: LeagueCountry) -> Int {
        switch country {
        case .spain: return 1_000_000           // Copa del Rey: about €1.2m
        case .italy: return 6_000_000           // Coppa Italia: about €7.1m
        case .france: return 1_050_000          // Coupe de France: about €1.22m
        case .brazil: return 13_400_000         // Copa do Brasil: about R$96m
        case .russia: return 2_800_000
        case .poland: return 1_000_000          // PLN 5m
        case .saudiArabia: return 850_000
        case .japan: return 750_000             // Emperor's Cup: ¥150m
        case .scotland: return 500_000
        case .turkey: return 600_000
        case .belgium, .austria, .netherlands: return 350_000
        case .greece, .switzerland: return 350_000
        case .portugal: return 300_000
        case .southKorea, .czechRepublic, .romania, .argentina, .mexico: return 250_000
        case .unitedStates: return 220_000
        // Women's cups. The Women's FA Cup pays £430k to the winner in the
        // final (about £0.6m over the run); the others are far smaller.
        case .englandWomen: return 600_000
        case .spainWomen, .germanyWomen, .franceWomen: return 100_000
        case .italyWomen, .unitedStatesWomen: return 60_000
        case .norway, .denmark, .croatia: return 200_000
        case .sweden: return 100_000
        case .serbia, .australia: return 60_000
        case .ukraine: return 20_000
        default: return 200_000
        }
    }
}
