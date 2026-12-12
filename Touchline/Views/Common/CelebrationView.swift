//
//  CelebrationView.swift
//  Touchline
//
//  The cutscene for a title, a promotion, a cup or a European trophy: a
//  stadium at night in the club's colours, sweeping floodlights, the trophy
//  rising on a burst of light, fireworks overhead, confetti and streamers
//  falling, and the crowd jumping below.
//

import SwiftUI

struct CelebrationView: View {
    @Environment(GameState.self) private var gameState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let celebration: Celebration

    @State private var lifted = false
    @State private var showText = false
    @State private var start = Date()

    private var club: Club? { gameState.club(withId: celebration.clubId) }

    private static let gold = Color(hex: "FFD45C")

    private var symbol: String {
        switch celebration.kind {
        case .champions, .europe: return "trophy.fill"
        case .cup: return "trophy.circle.fill"
        case .promotion: return "arrow.up.circle.fill"
        }
    }

    private var ribbon: String {
        switch celebration.kind {
        case .champions: return "CHAMPIONS"
        case .promotion: return "PROMOTED"
        case .cup: return "CUP WINNERS"
        case .europe: return "KINGS OF EUROPE"
        }
    }

    var body: some View {
        let primary = Color(hex: club?.primaryColor ?? "#1F3A93")
        let secondary = Color(hex: club?.secondaryColor ?? "#FFFFFF")
        ZStack {
            // Night sky over the ground, washed in the club's colour.
            LinearGradient(colors: [Color.black, primary.opacity(0.85), Color.black],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            RadialGradient(colors: [primary.opacity(0.9), .clear], center: .center, startRadius: 10, endRadius: 420)
                .ignoresSafeArea()

            // Everything that moves is drawn in one canvas.
            scene(primary: primary, secondary: secondary)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            VStack(spacing: 18) {
                Spacer(minLength: 20)
                trophy
                Text(ribbon)
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .tracking(6)
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 7)
                    .background(
                        Capsule().fill(LinearGradient(colors: [Self.gold, Color(hex: "FFF2B0"), Self.gold],
                                                      startPoint: .leading, endPoint: .trailing))
                    )
                    .shadow(color: Self.gold.opacity(0.7), radius: 12)
                    .scaleEffect(showText ? 1 : 0.4)
                    .opacity(showText ? 1 : 0)
                    .accessibilityHidden(true)
                Text(celebration.title)
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [.white, Self.gold], startPoint: .top, endPoint: .bottom)
                    )
                    .shadow(color: .black.opacity(0.6), radius: 6, y: 3)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 16)
                    .opacity(showText ? 1 : 0)
                    .scaleEffect(showText ? 1 : 1.8)
                if let club {
                    HStack(spacing: 10) {
                        CrestView(club: club, size: 44)
                        Text(club.name.uppercased())
                            .font(.gfDisplay(22))
                            .foregroundStyle(.white)
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.black.opacity(0.35)))
                    .overlay(Capsule().stroke(secondary.opacity(0.7), lineWidth: 1.5))
                    .opacity(showText ? 1 : 0)
                    .offset(y: showText ? 0 : 30)
                }
                Text(celebration.subtitle)
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .opacity(showText ? 1 : 0)
                Spacer(minLength: 20)
                Button {
                    gameState.celebrationToShow = nil
                    try? SaveManager.shared.autoSave(gameState: gameState)
                    // The next win from a long sim, once this cover has closed.
                    if !gameState.celebrationQueue.isEmpty {
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(600))
                            gameState.showNextCelebration()
                        }
                    }
                } label: {
                    Text("Continue").font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.gfPrimary)
                .padding(.horizontal, 30)
                .padding(.bottom, 20)
            }
        }
        .accessibilityElement(children: .contain)
        .onAppear {
            start = Date()
            withAnimation(reduceMotion ? .none : .spring(response: 1.0, dampingFraction: 0.5).delay(0.3)) { lifted = true }
            withAnimation(reduceMotion ? .none : .spring(response: 0.7, dampingFraction: 0.6).delay(0.9)) { showText = true }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            CrowdAtmosphere.shared.celebration()
            AccessibilityNotification.Announcement("\(celebration.title) \(club?.name ?? ""). \(celebration.subtitle)").post()
        }
    }

    /// The trophy rising out of a glowing ring.
    private var trophy: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Self.gold.opacity(0.55), .clear], center: .center, startRadius: 4, endRadius: 120))
                .frame(width: 240, height: 240)
                .scaleEffect(lifted ? 1 : 0.2)
            Circle()
                .stroke(Self.gold.opacity(0.6), lineWidth: 3)
                .frame(width: 170, height: 170)
                .scaleEffect(lifted ? 1 : 0.4)
                .opacity(lifted ? 1 : 0)
            Image(systemName: symbol)
                .font(.system(size: 118))
                .foregroundStyle(
                    LinearGradient(colors: [Color(hex: "FFF2B0"), Self.gold, Color(hex: "C8961E")],
                                   startPoint: .top, endPoint: .bottom)
                )
                .shadow(color: Self.gold.opacity(0.9), radius: lifted ? 28 : 2)
                .scaleEffect(lifted ? 1.0 : 0.25)
                .rotationEffect(.degrees(lifted ? 0 : -30))
                .offset(y: lifted ? 0 : 140)
        }
        .accessibilityHidden(true)
    }

    // MARK: - The moving scene

    private func scene(primary: Color, secondary: Color) -> some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let t = reduceMotion ? 1.5 : timeline.date.timeIntervalSince(start)
                let w = Double(size.width), h = Double(size.height)
                let cx = w / 2, cy = h * 0.33
                let centre = CGPoint(x: cx, y: cy)
                let colours = [primary, secondary, Self.gold, .white]

                // Rays of light turning slowly behind the trophy.
                let rayCount = 18
                for i in 0..<rayCount {
                    let angle = Double(i) / Double(rayCount) * 2 * .pi + t * 0.15
                    var ray = Path()
                    ray.move(to: centre)
                    ray.addLine(to: CGPoint(x: cx + cos(angle - 0.06) * w * 1.2, y: cy + sin(angle - 0.06) * w * 1.2))
                    ray.addLine(to: CGPoint(x: cx + cos(angle + 0.06) * w * 1.2, y: cy + sin(angle + 0.06) * w * 1.2))
                    ray.closeSubpath()
                    context.fill(ray, with: .color(Self.gold.opacity(i % 2 == 0 ? 0.10 : 0.05)))
                }

                // Two floodlight beams sweeping from the corners of the roof.
                for side in [0.0, 1.0] {
                    let ox = side * w
                    let origin = CGPoint(x: ox, y: 0)
                    let swing = sin(t * 0.8 + side * 2) * 0.35
                    let aim = (side == 0 ? 0.9 : .pi - 0.9) + swing
                    var beam = Path()
                    beam.move(to: origin)
                    beam.addLine(to: CGPoint(x: ox + cos(aim - 0.12) * h, y: 0 + sin(aim - 0.12) * h))
                    beam.addLine(to: CGPoint(x: ox + cos(aim + 0.12) * h, y: 0 + sin(aim + 0.12) * h))
                    beam.closeSubpath()
                    context.fill(beam, with: .linearGradient(
                        Gradient(colors: [Color.white.opacity(0.35), .clear]),
                        startPoint: origin,
                        endPoint: CGPoint(x: ox + cos(aim) * h, y: 0 + sin(aim) * h)))
                }

                // Twinkling stars high in the sky.
                for i in 0..<40 {
                    let s = Double(i)
                    let x = (s * 131).truncatingRemainder(dividingBy: w)
                    let y = (s * 53).truncatingRemainder(dividingBy: h * 0.3)
                    let twinkle = 0.3 + 0.7 * abs(sin(t * 2 + s))
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2.5, height: 2.5)),
                                 with: .color(.white.opacity(twinkle * 0.8)))
                }

                // Fireworks: a new burst every so often, each fading as it spreads.
                let burstEvery = 0.9
                for b in 0..<6 {
                    let launch = Double(b) * burstEvery
                    let age = (t - launch).truncatingRemainder(dividingBy: burstEvery * 6)
                    guard t > launch, age >= 0, age < 1.8 else { continue }
                    let cycle = floor((t - launch) / (burstEvery * 6))
                    let seed = Double(b) * 7.3 + cycle * 3.1
                    let bx = w * (0.15 + 0.7 * abs(sin(seed * 1.7)))
                    let by = h * (0.08 + 0.22 * abs(cos(seed * 2.3)))
                    let colour = colours[(b + Int(cycle)) % colours.count]
                    let radius = age * 110
                    let fade = max(0, 1 - age / 1.8)
                    for p in 0..<28 {
                        let a = Double(p) / 28 * 2 * .pi
                        let px = bx + cos(a) * radius
                        let py = by + sin(a) * radius + age * age * 25
                        context.fill(Path(ellipseIn: CGRect(x: px - 2, y: py - 2, width: 4, height: 4)),
                                     with: .color(colour.opacity(fade)))
                        // A short trail behind each spark.
                        let tx = bx + cos(a) * radius * 0.8
                        let ty = by + sin(a) * radius * 0.8 + age * age * 20
                        context.fill(Path(ellipseIn: CGRect(x: tx - 1, y: ty - 1, width: 2, height: 2)),
                                     with: .color(colour.opacity(fade * 0.5)))
                    }
                }

                // Promotion: arrows rising up the screen.
                if celebration.kind == .promotion {
                    for i in 0..<10 {
                        let s = Double(i)
                        let x = (s * 97 + 40).truncatingRemainder(dividingBy: w)
                        let y = h - ((t * (60 + s * 7)) + s * 90).truncatingRemainder(dividingBy: h + 60)
                        var arrow = Path()
                        arrow.move(to: CGPoint(x: x, y: y))
                        arrow.addLine(to: CGPoint(x: x - 12, y: y + 16))
                        arrow.addLine(to: CGPoint(x: x + 12, y: y + 16))
                        arrow.closeSubpath()
                        context.fill(arrow, with: .color(Self.gold.opacity(0.35)))
                    }
                }

                // Confetti: paper that flips as it falls, plus a few gold streamers.
                for i in 0..<150 {
                    let seed = Double(i)
                    let speed = 60 + (seed * 37).truncatingRemainder(dividingBy: 110)
                    let x0 = (seed * 97).truncatingRemainder(dividingBy: w)
                    let sway = sin(t * 1.4 + seed) * 26
                    let y = ((t * speed) + seed * 41).truncatingRemainder(dividingBy: h + 40) - 20
                    var piece = context
                    piece.translateBy(x: x0 + sway, y: y)
                    piece.rotate(by: .radians(t * 2.5 + seed))
                    // Flipping: the paper narrows and widens as it turns over.
                    let flip = max(0.15, abs(cos(t * 4 + seed)))
                    piece.scaleBy(x: flip, y: 1)
                    let colour = colours[i % colours.count]
                    if i % 5 == 0 {
                        piece.fill(Path(ellipseIn: CGRect(x: -4, y: -4, width: 8, height: 8)), with: .color(colour))
                    } else {
                        piece.fill(Path(CGRect(x: -4, y: -7, width: 8, height: 14)), with: .color(colour))
                    }
                }
                for i in 0..<12 {
                    let seed = Double(i)
                    let x = (seed * 83 + 20).truncatingRemainder(dividingBy: w)
                    let y = ((t * (45 + seed * 4)) + seed * 70).truncatingRemainder(dividingBy: h + 120) - 100
                    var streamer = Path()
                    streamer.move(to: CGPoint(x: x, y: y))
                    for k in 1...8 {
                        let kk = Double(k)
                        streamer.addLine(to: CGPoint(x: x + sin(t * 3 + seed + kk) * 8, y: y + kk * 9))
                    }
                    context.stroke(streamer, with: .color((i % 2 == 0 ? Self.gold : secondary).opacity(0.9)), lineWidth: 3)
                }

                // The crowd: a band of supporters jumping, scarves raised.
                let crowdTop = h * 0.86
                context.fill(Path(CGRect(x: 0, y: crowdTop + 14, width: w, height: h - crowdTop)),
                             with: .color(.black.opacity(0.85)))
                let fans = Int(w / 14)
                for f in 0..<fans {
                    let s = Double(f)
                    let x = s * 14 + 7
                    let jump = max(0, sin(t * 7 + s * 1.3)) * 6
                    let headY = crowdTop + 4 - jump + (s * 13).truncatingRemainder(dividingBy: 6)
                    context.fill(Path(ellipseIn: CGRect(x: x - 5, y: headY, width: 10, height: 10)),
                                 with: .color(.black))
                    context.fill(Path(roundedRect: CGRect(x: x - 7, y: headY + 9, width: 14, height: 24), cornerRadius: 4),
                                 with: .color(.black))
                    // Every third fan holds a scarf up in the club's colours.
                    if f % 3 == 0 {
                        var scarf = Path()
                        scarf.move(to: CGPoint(x: x - 10, y: headY - 6))
                        scarf.addLine(to: CGPoint(x: x + 10, y: headY - 10 + sin(t * 6 + s) * 3))
                        context.stroke(scarf, with: .color(f % 2 == 0 ? primary : secondary), lineWidth: 4)
                    }
                }
            }
        }
    }
}
