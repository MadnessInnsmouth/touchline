//
//  MatchScene.swift
//  Touchline
//
//  The stadium behind Home, match day, the match and full time: the sky at
//  kick-off time (afternoon sun, dusk or a floodlit night), the weather the
//  match is really played in, stands full of both clubs' colours, and the
//  competition's own look (Champions League stars, Europa League orange,
//  Conference League green, cup gold, final night). Drawn in SwiftUI; only
//  the rain or snow moves, and only during the match itself.
//

import SwiftUI

/// What the match looks like.
struct MatchScene: Equatable {
    enum Occasion: Equatable { case league, cup, final, champions, europa, conference }
    enum DayTime: Equatable { case afternoon, dusk, night }

    var occasion: Occasion
    var time: DayTime
    var kickOff: String
    var weather: MatchWeather
    var homeColour: String
    var awayColour: String
    var stadium: String
    /// Rain and snow move (the live match only).
    var animated: Bool = false

    /// "Kick-off 20:00 at Anfield. A floodlit night, steady rain."
    var summary: String {
        let light: String
        switch time {
        case .afternoon: light = "An afternoon kick-off"
        case .dusk: light = "Kick-off as the sun goes down"
        case .night: light = "A floodlit night"
        }
        return "Kick-off \(kickOff) at \(stadium). \(light), \(weather.description)."
    }
}

extension GameState {
    /// The scene for a fixture: the same every time for the same match.
    func matchScene(for fixture: Fixture) -> MatchScene {
        let home = club(withId: fixture.homeClubId)
        let away = club(withId: fixture.awayClubId)
        let comp = fixture.competition.lowercased()
        let occasion: MatchScene.Occasion
        if comp.contains("champions") { occasion = .champions }
        else if comp.contains("europa") { occasion = .europa }
        else if comp.contains("conference") { occasion = .conference }
        else if fixture.cupRound == "Final" { occasion = .final }
        else if fixture.isCupTie { occasion = .cup }
        else { occasion = .league }

        // Kick-off: European and midweek nights at 20:00; weekends vary.
        let month = Int(fixture.date.dropFirst(5).prefix(2)) ?? 9
        let winter = [11, 12, 1, 2].contains(month)
        let weekday = Self.dayFormatter.date(from: fixture.date).map { Calendar(identifier: .gregorian).component(.weekday, from: $0) } ?? 7
        let midweek = (3...5).contains(weekday)
        let roll = abs(fixture.id.uuidString.hashValueStable) % 10
        let kickOff: String
        let time: MatchScene.DayTime
        if fixture.isEuropean || midweek {
            kickOff = "20:00"; time = .night
        } else if occasion == .final {
            kickOff = "17:30"; time = winter ? .night : .dusk
        } else if roll < 2 {
            kickOff = "12:30"; time = .afternoon
        } else if roll < 6 {
            kickOff = "15:00"; time = winter ? .dusk : .afternoon
        } else if roll < 8 {
            kickOff = "17:30"; time = winter ? .night : .dusk
        } else {
            kickOff = "20:00"; time = .night
        }
        return MatchScene(occasion: occasion, time: time, kickOff: kickOff,
                          weather: MatchWeather.forMatch(date: fixture.date, country: home?.leagueTier.country, fixtureId: fixture.id),
                          homeColour: home?.primaryColor ?? "#C8102E", awayColour: away?.primaryColor ?? "#1F3A93",
                          stadium: home?.stadium ?? "the stadium")
    }
}

private struct MatchSceneKey: EnvironmentKey {
    static let defaultValue: MatchScene? = nil
}

extension EnvironmentValues {
    /// The match the current screen is about, for the stadium backdrop.
    var matchScene: MatchScene? {
        get { self[MatchSceneKey.self] }
        set { self[MatchSceneKey.self] = newValue }
    }
}

struct MatchSceneBackground: View {
    let scene: MatchScene
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var wet: Bool { [.rain, .heavyRain].contains(scene.weather) }
    private var grey: Bool { [.cloudy, .rain, .heavyRain, .snow].contains(scene.weather) }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(colors: skyColours, startPoint: .top, endPoint: .bottom)
                occasionGlow
                Canvas { context, size in
                    drawSkyDetail(&context, size)
                    drawStands(&context, size)
                    drawPitch(&context, size)
                    if scene.time != .afternoon { drawFloodlights(&context, size) }
                }
                if scene.weather == .rain || scene.weather == .heavyRain || scene.weather == .snow {
                    if scene.animated && !reduceMotion {
                        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                            Canvas { context, size in
                                drawWeather(&context, size, t: timeline.date.timeIntervalSinceReferenceDate)
                            }
                        }
                    } else {
                        Canvas { context, size in drawWeather(&context, size, t: 0) }
                    }
                }
                // Keep cards readable over the picture.
                LinearGradient(colors: [.black.opacity(0.25), .black.opacity(0.45), .black.opacity(0.6)],
                               startPoint: .top, endPoint: .bottom)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    // MARK: Sky

    private var skyColours: [Color] {
        var colours: [Color]
        switch scene.time {
        case .afternoon: colours = [Color(hex: "2F6DB5"), Color(hex: "7DB4E6"), Color(hex: "BFD9EE")]
        case .dusk: colours = [Color(hex: "1B2552"), Color(hex: "8C3F4F"), Color(hex: "E58A4E")]
        case .night: colours = [Color(hex: "02050D"), Color(hex: "0A1430"), Color(hex: "13203F")]
        }
        // Competition nights take on their colours.
        switch scene.occasion {
        case .champions where scene.time == .night: colours = [Color(hex: "020A2E"), Color(hex: "0A1F6B"), Color(hex: "0A1640")]
        case .europa where scene.time == .night: colours = [Color(hex: "120600"), Color(hex: "4A2200"), Color(hex: "2A1200")]
        case .conference where scene.time == .night: colours = [Color(hex: "00120B"), Color(hex: "0B3F28"), Color(hex: "062A1A")]
        default: break
        }
        if grey {
            colours = colours.map { $0.mix(with: Color(hex: "5B6470"), by: scene.time == .night ? 0.25 : 0.5) }
        }
        return colours
    }

    private var occasionGlow: some View {
        let glow: Color
        switch scene.occasion {
        case .champions: glow = Color(hex: "C9D6FF")
        case .europa: glow = Color(hex: "FF8A1F")
        case .conference: glow = Color(hex: "1FE08A")
        case .final: glow = Color(hex: "FFD45C")
        case .cup: glow = Color(hex: "FFC857")
        case .league: glow = .clear
        }
        return RadialGradient(colors: [glow.opacity(0.3), .clear], center: .top, startRadius: 4, endRadius: 600)
    }

    private func drawSkyDetail(_ context: inout GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height
        switch scene.time {
        case .afternoon where !grey:
            let sun = CGRect(x: w * 0.72, y: h * 0.06, width: 64, height: 64)
            context.fill(Path(ellipseIn: sun.insetBy(dx: -40, dy: -40)), with: .color(Color(hex: "FFF3C4").opacity(0.18)))
            context.fill(Path(ellipseIn: sun), with: .color(Color(hex: "FFF6D8")))
        case .dusk where !grey:
            let sun = CGRect(x: w * 0.12, y: h * 0.3, width: 90, height: 90)
            context.fill(Path(ellipseIn: sun.insetBy(dx: -50, dy: -50)), with: .color(Color(hex: "FFB36B").opacity(0.22)))
            context.fill(Path(ellipseIn: sun), with: .color(Color(hex: "FFC98A").opacity(0.9)))
        case .night:
            if !grey {
                for i in 0..<60 {
                    let s = Double(i)
                    let x = (s * 137.5).truncatingRemainder(dividingBy: Double(w))
                    let y = (s * 41.3).truncatingRemainder(dividingBy: Double(h * 0.4))
                    let r = 0.8 + (s * 7).truncatingRemainder(dividingBy: 1.4)
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)), with: .color(.white.opacity(0.5)))
                }
                let moon = CGRect(x: w * 0.78, y: h * 0.07, width: 40, height: 40)
                context.fill(Path(ellipseIn: moon), with: .color(Color(hex: "F4F1E4")))
            }
            if scene.occasion == .champions {
                // The star ball: a ring of big stars over the stadium.
                let centre = CGPoint(x: w / 2, y: h * 0.2)
                let ring = min(w, h) * 0.3
                for k in 0..<8 {
                    let a = Double(k) / 8 * 2 * .pi
                    let c = CGPoint(x: centre.x + cos(a) * ring, y: centre.y + sin(a) * ring * 0.6)
                    context.fill(EuropeanNightBackground.star(at: c, radius: 14), with: .color(Color(hex: "C9D6FF").opacity(0.35)))
                }
            }
        default:
            // Low cloud.
            for i in 0..<5 {
                let s = Double(i)
                let rect = CGRect(x: (s * 173).truncatingRemainder(dividingBy: Double(w)) - 60, y: h * (0.05 + s * 0.05),
                                  width: 220, height: 50)
                context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.12)))
            }
        }
    }

    // MARK: Stadium

    private func drawStands(_ context: inout GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height
        let top = h * 0.46, bottom = h * 0.66
        // Roof and two tiers.
        var roof = Path()
        roof.move(to: CGPoint(x: 0, y: top - 18))
        roof.addLine(to: CGPoint(x: w, y: top - 30))
        roof.addLine(to: CGPoint(x: w, y: top))
        roof.addLine(to: CGPoint(x: 0, y: top))
        roof.closeSubpath()
        context.fill(roof, with: .color(Color(hex: "1A1F26")))
        context.fill(Path(CGRect(x: 0, y: top, width: w, height: bottom - top)), with: .color(Color(hex: "151A21")))
        // Advertising boards in the competition colours.
        let boardColour: Color
        switch scene.occasion {
        case .champions: boardColour = Color(hex: "0A1F6B")
        case .europa: boardColour = Color(hex: "E86A00")
        case .conference: boardColour = Color(hex: "0FA86A")
        case .final, .cup: boardColour = Color(hex: "B8860B")
        case .league: boardColour = Color(hex: scene.homeColour)
        }
        context.fill(Path(CGRect(x: 0, y: bottom - 10, width: w, height: 10)), with: .color(boardColour))
        // The crowd: home colours most of the way round, the away end on the right.
        let rows = 7
        let cols = Int(w / 7)
        let home = Color(hex: scene.homeColour)
        let away = Color(hex: scene.awayColour)
        for r in 0..<rows {
            for c in 0..<cols {
                let seed = Double(r * 977 + c * 131)
                let x = Double(c) * 7 + (seed * 0.37).truncatingRemainder(dividingBy: 3)
                let y = Double(top) + 6 + Double(r) * Double(bottom - top - 18) / Double(rows)
                let isAway = Double(c) > Double(cols) * 0.82
                let base = isAway ? away : home
                let shade = (seed * 0.013).truncatingRemainder(dividingBy: 1)
                let colour = shade < 0.18 ? Color.white.opacity(0.7) : base.opacity(0.55 + shade * 0.4)
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 4, height: 4)), with: .color(colour))
            }
        }
    }

    private func drawPitch(_ context: inout GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height
        let top = h * 0.66
        var pitch = Path()
        pitch.move(to: CGPoint(x: w * 0.12, y: top))
        pitch.addLine(to: CGPoint(x: w * 0.88, y: top))
        pitch.addLine(to: CGPoint(x: w * 1.2, y: h))
        pitch.addLine(to: CGPoint(x: -w * 0.2, y: h))
        pitch.closeSubpath()
        let grass = scene.time == .afternoon ? Color(hex: "2E8B4A") : Color(hex: "1F6B3A")
        context.fill(pitch, with: .linearGradient(Gradient(colors: [grass, grass.mix(with: .black, by: 0.3)]),
                                                  startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: h)))
        // Mown stripes, clipped to the pitch on a copy of the context so the
        // floodlights drawn afterwards are not clipped too.
        var striped = context
        striped.clip(to: pitch)
        let bands = 7
        for i in stride(from: 0, to: bands, by: 2) {
            let y0 = top + (h - top) * Double(i) / Double(bands)
            let y1 = top + (h - top) * Double(i + 1) / Double(bands)
            striped.fill(Path(CGRect(x: -w, y: y0, width: w * 3, height: y1 - y0)), with: .color(.white.opacity(wet ? 0.08 : 0.05)))
        }
        if scene.weather == .snow {
            context.fill(pitch, with: .color(.white.opacity(0.35)))
        }
        context.stroke(pitch, with: .color(.white.opacity(0.7)), lineWidth: 2)
        let circle = CGRect(x: w * 0.38, y: top + (h - top) * 0.45, width: w * 0.24, height: (h - top) * 0.22)
        context.stroke(Path(ellipseIn: circle), with: .color(.white.opacity(0.6)), lineWidth: 2)
    }

    private func drawFloodlights(_ context: inout GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height
        for x in [w * 0.06, w * 0.94] {
            let lamp = CGPoint(x: x, y: h * 0.18)
            context.fill(Path(CGRect(x: x - 2, y: lamp.y, width: 4, height: h * 0.3)), with: .color(Color(hex: "2A2F36")))
            context.fill(Path(CGRect(x: x - 22, y: lamp.y - 10, width: 44, height: 16)), with: .color(Color(hex: "FFF8E0")))
            var beam = Path()
            beam.move(to: lamp)
            beam.addLine(to: CGPoint(x: w * 0.3, y: h * 0.8))
            beam.addLine(to: CGPoint(x: w * 0.7, y: h * 0.8))
            beam.closeSubpath()
            context.fill(beam, with: .linearGradient(Gradient(colors: [Color(hex: "FFF8E0").opacity(0.22), .clear]),
                                                     startPoint: lamp, endPoint: CGPoint(x: w / 2, y: h * 0.8)))
            context.fill(Path(ellipseIn: CGRect(x: x - 60, y: lamp.y - 50, width: 120, height: 90)),
                         with: .color(Color(hex: "FFF8E0").opacity(0.12)))
        }
    }

    // MARK: Weather

    private func drawWeather(_ context: inout GraphicsContext, _ size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let snow = scene.weather == .snow
        let count = scene.weather == .heavyRain ? 110 : snow ? 70 : 60
        let speed = snow ? 40.0 : 520.0
        for i in 0..<count {
            let s = Double(i)
            let x0 = (s * 97.3).truncatingRemainder(dividingBy: Double(w))
            let phase = (s * 53.7).truncatingRemainder(dividingBy: Double(h))
            let y = (phase + t * speed * (0.8 + (s * 0.07).truncatingRemainder(dividingBy: 0.4)))
                .truncatingRemainder(dividingBy: Double(h))
            if snow {
                let drift = sin(t + s) * 8
                context.fill(Path(ellipseIn: CGRect(x: x0 + drift, y: y, width: 3.5, height: 3.5)), with: .color(.white.opacity(0.85)))
            } else {
                var p = Path()
                p.move(to: CGPoint(x: x0, y: y))
                p.addLine(to: CGPoint(x: x0 - 3, y: y + 14))
                context.stroke(p, with: .color(.white.opacity(0.35)), lineWidth: 1)
            }
        }
    }
}

extension Color {
    /// Blends towards `other` by `amount` (0 to 1).
    func mix(with other: Color, by amount: Double) -> Color {
        let a = UIColor(self), b = UIColor(other)
        var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(amount)
        return Color(red: Double(r1 + (r2 - r1) * t), green: Double(g1 + (g2 - g1) * t),
                     blue: Double(b1 + (b2 - b1) * t), opacity: Double(a1 + (a2 - a1) * t))
    }
}
